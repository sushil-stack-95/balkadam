import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Inject,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import crypto from 'node:crypto';
import { APP_CONFIG } from './config';
import {
  extractIncludedGstPaise,
  hashPassword,
  normalizeGiftCode,
  sha256Hex,
  signJwtHs256,
  verifyJwtHs256,
  verifyPassword,
  verifyRazorpayPaymentSignature,
  verifyRazorpayWebhookSignature,
} from './crypto.util';
import { buildGstInvoice, renderGstInvoiceHtml } from './invoice.util';
import { createUpstreamRazorpayOrder } from './razorpay.client';
import { RateLimiter } from './rate-limit.util';
import { StoreService } from './store.service';
import type {
  AgeZone,
  BillingChannel,
  ChildProfileRecord,
  EntitlementRecord,
  Lang,
  OrderRecord,
  PricingPlanRecord,
  UserRecord,
  UserRole,
} from './types';

export interface ActiveAccessSummary {
  planCode: string;
  tier: string;
  moduleScope: string;
  maxChildProfiles: number;
  includesVoiceStudio: boolean;
  includesPdfs: boolean;
  includesFutureUpdates: boolean;
  isTrialActive: boolean;
  trialEndsAt: string | null;
  expiresAt: string | null;
  earlyBirdLifetimeEligible: boolean;
}

@Injectable()
export class ApiService {
  readonly rateLimiter = new RateLimiter();

  constructor(@Inject(StoreService) private readonly store: StoreService) {}

  registerParent(input: {
    phone?: string;
    email?: string;
    displayName?: string;
    password?: string;
    authProvider?: 'phone_otp' | 'google' | 'email_otp' | 'password';
    dpdpConsentAccepted: boolean;
    dpdpConsentVersion?: string;
  }): { user: Omit<UserRecord, 'passwordHash'>; authToken: string; offlineToken: string; access: ActiveAccessSummary } {
    if (!input.dpdpConsentAccepted) {
      throw new BadRequestException('DPDP Act 2023 parental consent is required.');
    }
    const phone = input.phone?.trim() || null;
    const email = input.email?.trim().toLowerCase() || null;
    if (!phone && !email) {
      throw new BadRequestException('Phone or email is required.');
    }

    for (const existing of this.store.users.values()) {
      if (existing.status === 'active') {
        if ((phone && existing.phone === phone) || (email && existing.email === email)) {
          if (input.authProvider === 'password') {
            throw new ConflictException('Account already exists. Please login instead.');
          }
          const authToken = this.issueAuthToken(existing);
          const access = this.computeActiveAccess(existing);
          return {
            user: this.sanitizeUser(existing),
            authToken,
            offlineToken: this.issueOfflineEntitlementToken(existing.id, access),
            access,
          };
        }
      }
    }

    const now = new Date();
    const trialEnds = new Date(now.getTime() + APP_CONFIG.trialDays * 24 * 60 * 60 * 1000);
    const user: UserRecord = {
      id: crypto.randomUUID(),
      phone,
      email,
      displayName: input.displayName?.trim() || null,
      passwordHash: input.password ? hashPassword(input.password) : null,
      role: 'parent',
      authProvider: input.authProvider ?? (phone ? 'phone_otp' : 'email_otp'),
      dpdpConsentAccepted: true,
      dpdpConsentVersion: input.dpdpConsentVersion ?? APP_CONFIG.dpdpPolicyVersion,
      dpdpConsentAt: now.toISOString(),
      trialStartedAt: now.toISOString(),
      trialEndsAt: trialEnds.toISOString(),
      status: 'active',
      createdAt: now.toISOString(),
    };
    this.store.persistUser(user);

    const access = this.computeActiveAccess(user);
    return {
      user: this.sanitizeUser(user),
      authToken: this.issueAuthToken(user),
      offlineToken: this.issueOfflineEntitlementToken(user.id, access),
      access,
    };
  }

  getPublicAuthConfig() {
    return {
      googleClientId: APP_CONFIG.googleClientId.trim() || null,
      googleEnabled: Boolean(APP_CONFIG.googleClientId.trim()),
      dpdpPolicyVersion: APP_CONFIG.dpdpPolicyVersion,
    };
  }

  /** Verifies Google Identity Services ID token and logs in or registers parent */
  async loginWithGoogle(input: {
    idToken: string;
    dpdpConsentAccepted?: boolean;
    dpdpConsentVersion?: string;
  }) {
    const clientId = APP_CONFIG.googleClientId.trim();
    if (!clientId) {
      throw new BadRequestException('Google Sign-In is not configured yet (missing GOOGLE_CLIENT_ID).');
    }
    const token = input.idToken?.trim();
    if (!token) {
      throw new BadRequestException('Missing Google idToken.');
    }

    const res = await fetch(
      `https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(token)}`,
    );
    if (!res.ok) {
      throw new UnauthorizedException('Invalid Google Sign-In token.');
    }
    const claims = (await res.json()) as {
      aud?: string;
      email?: string;
      email_verified?: string | boolean;
      name?: string;
      exp?: string;
    };

    if (claims.aud !== clientId) {
      throw new UnauthorizedException('Google token audience mismatch.');
    }
    const verified = claims.email_verified === true || claims.email_verified === 'true';
    const email = claims.email?.trim().toLowerCase();
    if (!email || !verified) {
      throw new UnauthorizedException('Google account email is not verified.');
    }
    if (claims.exp && Number(claims.exp) < Math.floor(Date.now() / 1000)) {
      throw new UnauthorizedException('Google token has expired.');
    }

    // Existing account? Log in directly (preserves admin/parent role & entitlements)
    const existing = [...this.store.users.values()].find(
      (u) => u.status === 'active' && u.email?.toLowerCase() === email,
    );
    if (existing) {
      const access = this.computeActiveAccess(existing);
      return {
        user: this.sanitizeUser(existing),
        authToken: this.issueAuthToken(existing),
        offlineToken: this.issueOfflineEntitlementToken(existing.id, access),
        access,
      };
    }

    // New parent signup -> requires DPDP Act 2023 parental consent
    return this.registerParent({
      email,
      displayName: claims.name,
      authProvider: 'google',
      dpdpConsentAccepted: Boolean(input.dpdpConsentAccepted),
      dpdpConsentVersion: input.dpdpConsentVersion,
    });
  }

  /** Web & Admin login with email/phone + password (works without SMS OTP provider) */
  loginWithPassword(identifierRaw: string, password: string) {
    const idClean = identifierRaw.trim().toLowerCase();
    this.rateLimiter.check(`pw_login:${idClean}`, 10, 60_000);
    if (!idClean || !password) {
      throw new BadRequestException('Email/phone and password are required.');
    }

    const user = [...this.store.users.values()].find(
      (u) =>
        u.status === 'active' &&
        (u.email?.toLowerCase() === idClean || u.phone === identifierRaw.trim()),
    );
    if (!user || !verifyPassword(password, user.passwordHash)) {
      throw new UnauthorizedException('Invalid email/phone or password.');
    }

    const access = this.computeActiveAccess(user);
    return {
      user: this.sanitizeUser(user),
      authToken: this.issueAuthToken(user),
      offlineToken: this.issueOfflineEntitlementToken(user.id, access),
      access,
    };
  }

  getMe(user: UserRecord) {
    const access = this.computeActiveAccess(user);
    return {
      user: this.sanitizeUser(user),
      access,
      profiles: this.listChildProfiles(user),
      orders: this.listUserOrders(user),
      offlineToken: this.issueOfflineEntitlementToken(user.id, access),
    };
  }

  authenticateBearer(authHeader?: string): UserRecord {
    if (!authHeader?.startsWith('Bearer ')) {
      throw new UnauthorizedException('Missing Bearer token');
    }
    const token = authHeader.slice(7).trim();
    let payload: { sub: string; typ: string };
    try {
      payload = verifyJwtHs256<{ sub: string; typ: string }>(token, APP_CONFIG.jwtSecret);
    } catch {
      throw new UnauthorizedException('Invalid or expired token');
    }
    if (payload.typ !== 'auth') {
      throw new UnauthorizedException('Invalid token type');
    }
    const user = this.store.users.get(payload.sub);
    if (!user || user.status !== 'active') {
      throw new UnauthorizedException('Account not found or deleted');
    }
    return user;
  }

  listChildProfiles(user: UserRecord): ChildProfileRecord[] {
    return [...this.store.childProfiles.values()].filter(
      (p) => p.userId === user.id && p.isActive,
    );
  }

  createChildProfile(
    user: UserRecord,
    input: {
      nickname: string;
      avatarKey?: string;
      ageZone: AgeZone;
      manualZoneOverride?: boolean;
      preferredLang?: Lang;
    },
  ): ChildProfileRecord {
    const nickname = input.nickname?.trim();
    if (!nickname || nickname.length > 40) {
      throw new BadRequestException('Child nickname must be 1–40 characters.');
    }
    if (!['1_2', '3_4', '5_6'].includes(input.ageZone)) {
      throw new BadRequestException('Invalid ageZone (use 1_2, 3_4, or 5_6).');
    }
    const existing = this.listChildProfiles(user);
    const access = this.computeActiveAccess(user);
    if (existing.length >= access.maxChildProfiles) {
      throw new ForbiddenException(
        `Your current plan allows up to ${access.maxChildProfiles} child profile(s). Upgrade to Annual Family or Lifetime for up to 3 kids.`,
      );
    }

    const profile: ChildProfileRecord = {
      id: crypto.randomUUID(),
      userId: user.id,
      nickname,
      avatarKey: input.avatarKey ?? 'lotus_cub',
      ageZone: input.ageZone,
      manualZoneOverride: Boolean(input.manualZoneOverride),
      preferredLang: input.preferredLang ?? 'hi',
      isActive: true,
      createdAt: new Date().toISOString(),
    };
    this.store.persistChildProfile(profile);
    return profile;
  }

  getCatalogManifest() {
    return {
      schemaVersion: 2,
      packs: this.store.packManifests,
      defaultHabits: this.store.defaultHabits,
      dpdpPolicyVersion: APP_CONFIG.dpdpPolicyVersion,
    };
  }

  getPricingPlans(user?: UserRecord) {
    const earlyEligible = user ? this.isEarlyBirdEligible(user) : true;
    const plans = this.store.pricingPlans
      .filter((p) => p.isActive && p.tier !== 'downsell')
      .map((p) => ({
        ...p,
        recommended: p.code === 'annual_launch' || p.code === 'annual_regular',
        availableNow:
          p.code === 'lifetime_early' ? earlyEligible : p.code !== 'annual_regular',
        priceInr: p.amountPaise / 100,
        gstIncludedInr: extractIncludedGstPaise(p.amountPaise) / 100,
      }))
      .sort((a, b) => a.displayOrder - b.displayOrder);

    return {
      currency: 'INR',
      gstIncluded: true,
      upiMethods: ['intent', 'qr', 'collect', 'autopay_optional'],
      autoDebitDefault: false,
      plans,
    };
  }

  /** Creates a Razorpay order via upstream API (or mock in local dev) using server-side plan price & upgrade credits */
  async createRazorpayOrder(
    user: UserRecord,
    input: {
      planCode: string;
      billingChannel?: BillingChannel;
      autoPayRequested?: boolean;
    },
  ) {
    this.rateLimiter.check(`order:${user.id}`, 10, 60_000);
    const plan = this.findPlanOrThrow(input.planCode);
    if (plan.billingType === 'free') {
      throw new BadRequestException('Free plan does not require payment.');
    }
    if (plan.code === 'lifetime_early' && !this.isEarlyBirdEligible(user)) {
      throw new ForbiddenException('7-day early-bird lifetime offer has ended.');
    }
    if (input.autoPayRequested && plan.billingType !== 'annual') {
      throw new BadRequestException('Optional UPI AutoPay is only supported on Annual Family Pass.');
    }

    const creditPaise = this.computeUpgradeCreditPaise(user.id, plan);
    const netPayablePaise = Math.max(0, plan.amountPaise - creditPaise);
    const gstPaise = extractIncludedGstPaise(netPayablePaise);
    const now = new Date().toISOString();
    const internalOrderId = crypto.randomUUID();

    const upstream = await createUpstreamRazorpayOrder({
      amountPaise: netPayablePaise,
      currency: 'INR',
      receipt: `bs_${internalOrderId.slice(0, 12)}`,
      notes: {
        user_id: user.id,
        plan_code: plan.code,
        billing_channel: input.billingChannel ?? 'play_alt_billing',
      },
    });
    const razorpayOrderId = upstream.id;

    const order: OrderRecord = {
      id: internalOrderId,
      userId: user.id,
      planCode: plan.code,
      razorpayOrderId,
      billingChannel: input.billingChannel ?? 'play_alt_billing',
      grossAmountPaise: plan.amountPaise,
      upgradeCreditPaise: creditPaise,
      netPayablePaise,
      gstAmountPaise: gstPaise,
      currency: 'INR',
      autoPayRequested: Boolean(input.autoPayRequested),
      status: 'created',
      invoiceNumber: null,
      createdAt: now,
      updatedAt: now,
    };
    this.store.persistOrder(order);

    return {
      order,
      upstreamMode: upstream.mode,
      razorpayCheckout: {
        key: APP_CONFIG.razorpayKeyId,
        order_id: order.razorpayOrderId,
        amount: order.netPayablePaise,
        currency: 'INR',
        name: 'BalKadam',
        description: plan.name,
        prefill: { contact: user.phone ?? undefined, email: user.email ?? undefined },
        method: { upi: true, card: true, netbanking: true, wallet: false },
        upi_auto_pay: order.autoPayRequested,
      },
    };
  }

  /** Verify client Razorpay Checkout signature & grant entitlement idempotently */
  verifyPayment(
    user: UserRecord,
    input: {
      razorpayOrderId: string;
      razorpayPaymentId: string;
      razorpaySignature: string;
      method?: string;
      upiFlow?: string;
    },
  ) {
    const order = [...this.store.orders.values()].find(
      (o) => o.razorpayOrderId === input.razorpayOrderId && o.userId === user.id,
    );
    if (!order) {
      throw new NotFoundException('Order not found for this user.');
    }

    const valid = verifyRazorpayPaymentSignature(
      input.razorpayOrderId,
      input.razorpayPaymentId,
      input.razorpaySignature,
      APP_CONFIG.razorpayKeySecret,
    );
    if (!valid) {
      throw new UnauthorizedException('Invalid Razorpay payment signature.');
    }

    return this.fulfillOrderPayment(order, {
      razorpayPaymentId: input.razorpayPaymentId,
      razorpaySignature: input.razorpaySignature,
      method: input.method ?? 'upi',
      upiFlow: input.upiFlow ?? 'intent',
      webhookEventId: null,
    });
  }

  /** Idempotent Razorpay webhook handler (payment.captured) */
  handleRazorpayWebhook(rawBody: string, signatureHeader?: string) {
    if (
      !signatureHeader ||
      !verifyRazorpayWebhookSignature(
        rawBody,
        signatureHeader,
        APP_CONFIG.razorpayWebhookSecret,
      )
    ) {
      throw new UnauthorizedException('Invalid webhook signature.');
    }

    const event = JSON.parse(rawBody) as {
      id?: string;
      event?: string;
      payload?: {
        payment?: {
          entity?: {
            id?: string;
            order_id?: string;
            method?: string;
            amount?: number;
          };
        };
      };
    };

    const eventId = event.id ?? '';
    if (eventId && this.store.processedWebhookIds.has(eventId)) {
      return { status: 'ignored_duplicate', eventId };
    }
    if (event.event !== 'payment.captured') {
      return { status: 'ignored_event', event: event.event };
    }

    const entity = event.payload?.payment?.entity;
    if (!entity?.order_id || !entity?.id) {
      throw new BadRequestException('Malformed Razorpay webhook payload.');
    }
    const order = [...this.store.orders.values()].find(
      (o) => o.razorpayOrderId === entity.order_id,
    );
    if (!order) {
      throw new NotFoundException('Order referenced by webhook not found.');
    }

    if (eventId) this.store.processedWebhookIds.add(eventId);
    return this.fulfillOrderPayment(order, {
      razorpayPaymentId: entity.id,
      razorpaySignature: null,
      method: entity.method ?? 'upi',
      upiFlow: 'webhook_confirmed',
      webhookEventId: eventId || null,
    });
  }

  /** Single-use gift code redemption (for external Gift Box QR / Scratch Card) */
  redeemGiftCode(user: UserRecord, rawCode: string) {
    this.rateLimiter.check(`gift:${user.id}`, 8, 60_000);
    const normalized = normalizeGiftCode(rawCode);
    if (normalized.length < 8) {
      throw new BadRequestException('Invalid gift code format.');
    }
    const codeHash = sha256Hex(normalized);
    const gift = this.store.giftCodes.get(codeHash);
    if (!gift) {
      throw new NotFoundException('Gift code not found.');
    }
    if (gift.status !== 'unused') {
      throw new ConflictException(`Gift code is already ${gift.status}.`);
    }
    if (gift.expiresAt && new Date(gift.expiresAt).getTime() < Date.now()) {
      throw new BadRequestException('Gift code has expired.');
    }

    const plan = this.findPlanOrThrow(gift.planCode);
    const now = new Date();
    gift.status = 'redeemed';
    gift.redeemedByUserId = user.id;
    gift.redeemedAt = now.toISOString();
    this.store.persistGiftCode(gift);

    const entitlement = this.grantEntitlement(user.id, plan, null);
    const access = this.computeActiveAccess(user);
    return {
      redeemed: true,
      greetingMessage: gift.greetingMessage,
      entitlement,
      access,
      offlineToken: this.issueOfflineEntitlementToken(user.id, access),
    };
  }

  getEntitlementStatus(user: UserRecord) {
    const access = this.computeActiveAccess(user);
    return {
      access,
      offlineToken: this.issueOfflineEntitlementToken(user.id, access),
      profilesCount: this.listChildProfiles(user).length,
    };
  }

  listUserOrders(user: UserRecord) {
    return [...this.store.orders.values()]
      .filter((o) => o.userId === user.id)
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  }

  getOrderInvoice(user: UserRecord, orderId: string) {
    const order = this.store.orders.get(orderId);
    if (!order || order.userId !== user.id) {
      throw new NotFoundException('Order not found for this user.');
    }
    const plan = this.findPlanOrThrow(order.planCode);
    const data = buildGstInvoice(order, plan, user);
    return {
      invoice: data,
      html: renderGstInvoiceHtml(data),
    };
  }

  // -------------------- RBAC ADMIN METHODS --------------------
  private requireRole(user: UserRecord, allowed: UserRole[]): void {
    if (!allowed.includes(user.role)) {
      throw new ForbiddenException(
        `Access denied for role "${user.role}". Required: ${allowed.join(' | ')}.`,
      );
    }
  }

  private writeAudit(
    actor: UserRecord,
    action: string,
    targetType: string | null,
    targetId: string | null,
    meta: Record<string, unknown> | null = null,
  ): void {
    this.store.auditLogs.unshift({
      id: crypto.randomUUID(),
      actorUserId: actor.id,
      actorRole: actor.role,
      action,
      targetType,
      targetId,
      meta,
      createdAt: new Date().toISOString(),
    });
    if (this.store.auditLogs.length > 200) this.store.auditLogs.length = 200;
  }

  adminGetOverview(actor: UserRecord) {
    this.requireRole(actor, ['super_admin', 'content_manager', 'support', 'finance_viewer']);
    const users = [...this.store.users.values()].filter((u) => u.status === 'active');
    const orders = [...this.store.orders.values()];
    const paidOrders = orders.filter((o) => o.status === 'paid');
    const grossRevenueInr = paidOrders.reduce((s, o) => s + o.netPayablePaise, 0) / 100;
    const paidUsers = new Set(paidOrders.map((o) => o.userId)).size;
    const totalParents = users.filter((u) => u.role === 'parent').length;
    const trialToPaidPct =
      totalParents > 0 ? Math.round((paidUsers / totalParents) * 1000) / 10 : 0;
    const planBreakdown: Record<string, number> = {};
    for (const o of paidOrders) {
      planBreakdown[o.planCode] = (planBreakdown[o.planCode] ?? 0) + 1;
    }
    const trialUsers = users.filter(
      (u) => u.role === 'parent' && Date.now() <= new Date(u.trialEndsAt).getTime(),
    ).length;

    return {
      actorRole: actor.role,
      kpis: {
        totalActiveUsers: users.length,
        totalParentUsers: totalParents,
        paidUsers,
        trialUsers,
        trialToPaidPct,
        planBreakdown,
        giftBoxWaitlistCount: this.store.giftBoxWaitlist.size,
        totalPaidOrders: paidOrders.length,
        grossRevenueInr,
        unusedGiftCodes: [...this.store.giftCodes.values()].filter((g) => g.status === 'unused')
          .length,
        totalContentPacks: this.store.packManifests.length,
      },
      recentAuditLogs: this.store.auditLogs.slice(0, 15),
    };
  }

  joinGiftBoxWaitlist(contactRaw: string, cityRaw?: string) {
    const contact = contactRaw.trim().toLowerCase();
    if (!contact || contact.length < 5) {
      throw new BadRequestException('Please enter a valid email or phone number.');
    }
    this.rateLimiter.check(`waitlist:${contact}`, 5, 60_000);
    const entry = {
      contact,
      city: cityRaw?.trim() || null,
      createdAt: new Date().toISOString(),
    };
    this.store.giftBoxWaitlist.set(contact, entry);
    return {
      joined: true,
      waitlistCount: this.store.giftBoxWaitlist.size,
      message: 'Added to BalKadam Gift Box pre-order waitlist!',
    };
  }

  adminListUsers(actor: UserRecord) {
    this.requireRole(actor, ['super_admin', 'support', 'finance_viewer']);
    return {
      users: [...this.store.users.values()].map((u) => ({
        ...this.sanitizeUser(u),
        profilesCount: this.listChildProfiles(u).length,
        activePlan: this.computeActiveAccess(u).planCode,
      })),
    };
  }

  adminUpdateUserRole(actor: UserRecord, targetUserId: string, newRole: UserRole) {
    this.requireRole(actor, ['super_admin']);
    const validRoles: UserRole[] = [
      'parent',
      'content_manager',
      'support',
      'finance_viewer',
      'super_admin',
    ];
    if (!validRoles.includes(newRole)) {
      throw new BadRequestException(`Invalid role: ${newRole}`);
    }
    const target = this.store.users.get(targetUserId);
    if (!target) throw new NotFoundException('User not found.');
    const oldRole = target.role;
    target.role = newRole;
    this.store.persistUser(target);
    this.writeAudit(actor, 'update_user_role', 'user', targetUserId, { oldRole, newRole });
    return { user: this.sanitizeUser(target) };
  }

  adminListOrders(actor: UserRecord) {
    this.requireRole(actor, ['super_admin', 'finance_viewer', 'support']);
    return {
      orders: [...this.store.orders.values()]
        .sort((a, b) => b.createdAt.localeCompare(a.createdAt))
        .map((o) => {
          const user = this.store.users.get(o.userId);
          return {
            ...o,
            userContact: user?.email ?? user?.phone ?? 'deleted',
            netPayableInr: o.netPayablePaise / 100,
          };
        }),
    };
  }

  adminListPlans(actor: UserRecord) {
    this.requireRole(actor, ['super_admin', 'finance_viewer']);
    return {
      plans: this.store.pricingPlans.map((p) => ({ ...p, priceInr: p.amountPaise / 100 })),
    };
  }

  adminUpdatePlan(
    actor: UserRecord,
    planCode: string,
    patch: { amountPaise?: number; isActive?: boolean },
  ) {
    this.requireRole(actor, ['super_admin', 'finance_viewer']);
    const plan = this.store.pricingPlans.find((p) => p.code === planCode);
    if (!plan) throw new NotFoundException('Pricing plan not found.');
    if (typeof patch.amountPaise === 'number' && patch.amountPaise >= 0) {
      plan.amountPaise = Math.round(patch.amountPaise);
    }
    if (typeof patch.isActive === 'boolean') {
      plan.isActive = patch.isActive;
    }
    this.store.persistPlanUpdate(plan);
    this.writeAudit(actor, 'update_pricing_plan', 'plan', planCode, {
      amountPaise: plan.amountPaise,
      isActive: plan.isActive,
    });
    return { plan: { ...plan, priceInr: plan.amountPaise / 100 } };
  }

  adminListGifts(actor: UserRecord) {
    this.requireRole(actor, ['super_admin', 'support']);
    return {
      gifts: [...this.store.giftCodes.values()].map((g) => ({
        id: g.id,
        planCode: g.planCode,
        senderOrderRef: g.senderOrderRef,
        greetingMessage: g.greetingMessage,
        status: g.status,
        redeemedAt: g.redeemedAt,
        expiresAt: g.expiresAt,
        createdAt: g.createdAt,
      })),
    };
  }

  adminGenerateGiftCode(
    actor: UserRecord,
    input: { planCode: string; greetingMessage?: string; senderOrderRef?: string },
  ) {
    this.requireRole(actor, ['super_admin', 'support']);
    const plan = this.findPlanOrThrow(input.planCode);
    const rawCode = `BS-${crypto.randomBytes(2).toString('hex').toUpperCase()}-${crypto.randomBytes(2).toString('hex').toUpperCase()}-${crypto.randomBytes(2).toString('hex').toUpperCase()}`;
    const codeHash = sha256Hex(normalizeGiftCode(rawCode));
    const record = {
      id: crypto.randomUUID(),
      codeHash,
      planCode: plan.code,
      senderOrderRef: input.senderOrderRef?.trim() || 'ADMIN-ISSUED',
      greetingMessage: input.greetingMessage?.trim() || 'Welcome to BalKadam!',
      status: 'unused' as const,
      redeemedByUserId: null,
      redeemedAt: null,
      expiresAt: new Date(Date.now() + 365 * 24 * 60 * 60 * 1000).toISOString(),
      createdAt: new Date().toISOString(),
    };
    this.store.persistGiftCode(record);
    this.writeAudit(actor, 'generate_gift_code', 'gift', record.id, { planCode: plan.code });
    return {
      code: rawCode, // Shown ONCE to admin — DB stores only SHA-256 hash!
      gift: { id: record.id, planCode: record.planCode, status: record.status },
    };
  }

  adminGetContentPacks(actor: UserRecord) {
    this.requireRole(actor, ['super_admin', 'content_manager']);
    return {
      packs: this.store.packManifests,
      defaultHabitsCount: this.store.defaultHabits.length,
    };
  }

  requireVoiceEditor(actor: UserRecord): void {
    this.requireRole(actor, ['super_admin', 'content_manager']);
  }

  recordVoiceAudit(actor: UserRecord, action: string, slotId: string, sizeBytes?: number): void {
    this.writeAudit(actor, action, 'voice_slot', slotId, sizeBytes ? { sizeBytes } : null);
  }

  /** DPDP Act 2023 + Google Play Account Deletion */
  deleteAccount(user: UserRecord) {
    user.status = 'deleted';
    user.phone = null;
    user.email = null;
    user.displayName = null;
    this.store.persistUser(user);
    this.store.persistSoftDeleteUser(user.id);
    for (const [id, profile] of this.store.childProfiles.entries()) {
      if (profile.userId === user.id) this.store.childProfiles.delete(id);
    }
    for (const [id, ent] of this.store.entitlements.entries()) {
      if (ent.userId === user.id) this.store.entitlements.delete(id);
    }
    return {
      deleted: true,
      note: 'User account, child profiles, and entitlements deleted. Tax invoices retained strictly as required by Indian law.',
    };
  }

  private fulfillOrderPayment(
    order: OrderRecord,
    input: {
      razorpayPaymentId: string;
      razorpaySignature: string | null;
      method: string;
      upiFlow: string;
      webhookEventId: string | null;
    },
  ) {
    if (order.status === 'paid') {
      const user = this.store.users.get(order.userId)!;
      const access = this.computeActiveAccess(user);
      return {
        status: 'already_paid',
        order,
        access,
        offlineToken: this.issueOfflineEntitlementToken(user.id, access),
      };
    }

    const now = new Date().toISOString();
    order.status = 'paid';
    order.invoiceNumber = `BS-${new Date().getUTCFullYear()}-${order.id.slice(0, 6).toUpperCase()}`;
    order.updatedAt = now;

    this.store.persistOrder(order);
    this.store.persistPayment({
      id: crypto.randomUUID(),
      orderId: order.id,
      razorpayPaymentId: input.razorpayPaymentId,
      razorpaySignature: input.razorpaySignature,
      signatureVerified: Boolean(input.razorpaySignature),
      method: input.method,
      upiFlow: input.upiFlow,
      amountPaise: order.netPayablePaise,
      status: 'captured',
      webhookEventId: input.webhookEventId,
      createdAt: now,
    });

    const plan = this.findPlanOrThrow(order.planCode);
    const entitlement = this.grantEntitlement(order.userId, plan, order.id);
    const user = this.store.users.get(order.userId)!;
    const access = this.computeActiveAccess(user);

    return {
      status: 'paid',
      order,
      entitlement,
      access,
      offlineToken: this.issueOfflineEntitlementToken(user.id, access),
    };
  }

  private grantEntitlement(
    userId: string,
    plan: PricingPlanRecord,
    orderId: string | null,
  ): EntitlementRecord {
    const now = new Date();
    const expiresAt =
      plan.durationDays === null
        ? null
        : new Date(now.getTime() + plan.durationDays * 24 * 60 * 60 * 1000).toISOString();

    const entitlement: EntitlementRecord = {
      id: crypto.randomUUID(),
      userId,
      planCode: plan.code,
      sourceOrderId: orderId,
      moduleScope: plan.moduleScope,
      maxChildProfiles: plan.maxChildProfiles,
      includesVoiceStudio: plan.includesVoiceStudio,
      includesPdfs: plan.includesPdfs,
      includesFutureUpdates: plan.includesFutureUpdates,
      startsAt: now.toISOString(),
      expiresAt,
      status: 'active',
      createdAt: now.toISOString(),
    };
    this.store.persistEntitlement(entitlement);
    return entitlement;
  }

  private computeUpgradeCreditPaise(userId: string, targetPlan: PricingPlanRecord): number {
    const now = Date.now();
    const paidOrders = [...this.store.orders.values()]
      .filter((o) => o.userId === userId && o.status === 'paid')
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt));

    const latest = paidOrders[0];
    if (!latest) return 0;

    const ageDays = (now - new Date(latest.createdAt).getTime()) / (24 * 60 * 60 * 1000);
    // 3-Month -> Annual within 30 days
    if (
      latest.planCode === 'pass_3m' &&
      targetPlan.tier === 'better' &&
      ageDays <= APP_CONFIG.upgrade3mToAnnualWindowDays
    ) {
      return Math.min(latest.netPayablePaise, targetPlan.amountPaise);
    }
    // Annual -> Lifetime within 60 days
    if (
      (latest.planCode === 'annual_launch' || latest.planCode === 'annual_regular') &&
      targetPlan.tier === 'best' &&
      ageDays <= APP_CONFIG.upgradeAnnualToLifetimeWindowDays
    ) {
      return Math.min(latest.netPayablePaise, targetPlan.amountPaise);
    }
    return 0;
  }

  private isEarlyBirdEligible(user: UserRecord): boolean {
    return Date.now() <= new Date(user.trialEndsAt).getTime();
  }

  private computeActiveAccess(user: UserRecord): ActiveAccessSummary {
    const now = Date.now();
    const activePaid = [...this.store.entitlements.values()]
      .filter((e) => e.userId === user.id && e.status === 'active')
      .filter((e) => e.expiresAt === null || new Date(e.expiresAt).getTime() > now)
      .sort((a, b) => b.maxChildProfiles - a.maxChildProfiles);

    const earlyEligible = this.isEarlyBirdEligible(user);

    if (activePaid.length > 0) {
      const best = activePaid.find((e) => e.expiresAt === null) ?? activePaid[0];
      const plan = this.store.pricingPlans.find((p) => p.code === best.planCode);
      return {
        planCode: best.planCode,
        tier: plan?.tier ?? 'better',
        moduleScope: best.moduleScope,
        maxChildProfiles: best.maxChildProfiles,
        includesVoiceStudio: best.includesVoiceStudio,
        includesPdfs: best.includesPdfs,
        includesFutureUpdates: best.includesFutureUpdates,
        isTrialActive: false,
        trialEndsAt: user.trialEndsAt,
        expiresAt: best.expiresAt,
        earlyBirdLifetimeEligible: earlyEligible,
      };
    }

    if (earlyEligible) {
      return {
        planCode: 'trial_7d',
        tier: 'better',
        moduleScope: 'all',
        maxChildProfiles: 3,
        includesVoiceStudio: true,
        includesPdfs: true,
        includesFutureUpdates: false,
        isTrialActive: true,
        trialEndsAt: user.trialEndsAt,
        expiresAt: user.trialEndsAt,
        earlyBirdLifetimeEligible: true,
      };
    }

    return {
      planCode: 'free_starter',
      tier: 'free',
      moduleScope: 'free_sample',
      maxChildProfiles: 1,
      includesVoiceStudio: false,
      includesPdfs: false,
      includesFutureUpdates: false,
      isTrialActive: false,
      trialEndsAt: user.trialEndsAt,
      expiresAt: null,
      earlyBirdLifetimeEligible: false,
    };
  }

  private findPlanOrThrow(code: string): PricingPlanRecord {
    const plan = this.store.pricingPlans.find((p) => p.code === code && p.isActive);
    if (!plan) throw new NotFoundException(`Unknown pricing plan: ${code}`);
    return plan;
  }

  private sanitizeUser(user: UserRecord): Omit<UserRecord, 'passwordHash'> {
    const { passwordHash: _omit, ...safe } = user;
    void _omit;
    return safe;
  }

  private issueAuthToken(user: UserRecord): string {
    const nowSec = Math.floor(Date.now() / 1000);
    return signJwtHs256(
      { sub: user.id, role: user.role, typ: 'auth', iat: nowSec, exp: nowSec + 30 * 24 * 3600 },
      APP_CONFIG.jwtSecret,
    );
  }

  /** Cached on user device so paid users work 100% offline between syncs */
  private issueOfflineEntitlementToken(userId: string, access: ActiveAccessSummary): string {
    const nowSec = Math.floor(Date.now() / 1000);
    return signJwtHs256(
      {
        sub: userId,
        typ: 'offline_entitlement',
        planCode: access.planCode,
        moduleScope: access.moduleScope,
        maxChildProfiles: access.maxChildProfiles,
        includesVoiceStudio: access.includesVoiceStudio,
        includesPdfs: access.includesPdfs,
        expAt: access.expiresAt,
        iat: nowSec,
        exp: nowSec + 14 * 24 * 3600,
      },
      APP_CONFIG.jwtSecret,
    );
  }
}
