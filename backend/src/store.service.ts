import { Injectable, type OnModuleDestroy, type OnModuleInit } from '@nestjs/common';
import fs from 'node:fs';
import path from 'node:path';
import { APP_CONFIG } from './config';
import { hashPassword, sha256Hex, normalizeGiftCode } from './crypto.util';
import { createMysqlFromEnv, type MysqlRepository } from './mysql-store';
import type {
  AuditLogRecord,
  ChildProfileRecord,
  DefaultHabitRecord,
  EntitlementRecord,
  GiftCodeRecord,
  OrderRecord,
  PackManifestRecord,
  PaymentRecord,
  PricingPlanRecord,
  UserRecord,
} from './types';

/**
 * In-memory lean repository mirroring MySQL 8 schema (001_schema.sql).
 * Loads default manifests & habits directly from ../content so single-source-of-truth stays synced.
 */
@Injectable()
export class StoreService implements OnModuleInit, OnModuleDestroy {
  readonly users = new Map<string, UserRecord>();
  readonly childProfiles = new Map<string, ChildProfileRecord>();
  readonly orders = new Map<string, OrderRecord>();
  readonly payments = new Map<string, PaymentRecord>();
  readonly entitlements = new Map<string, EntitlementRecord>();
  readonly giftCodes = new Map<string, GiftCodeRecord>();
  readonly giftBoxWaitlist = new Map<string, { contact: string; city: string | null; createdAt: string }>();
  readonly auditLogs: AuditLogRecord[] = [];
  readonly processedWebhookIds = new Set<string>();
  pricingPlans: PricingPlanRecord[];
  readonly packManifests: PackManifestRecord[];
  readonly defaultHabits: DefaultHabitRecord[];
  private mysql: MysqlRepository | null = null;

  constructor() {
    this.pricingPlans = this.seedPricingPlans();
    this.packManifests = this.loadPackManifests();
    this.defaultHabits = this.loadDefaultHabits();
    this.seedDemoGiftCode();
    this.seedDefaultAdmin();
  }

  async onModuleInit(): Promise<void> {
    const repo = createMysqlFromEnv();
    if (!repo) {
      console.log('StoreService: DB_HOST not set -> running in in-memory mode.');
      return;
    }
    try {
      await repo.ping();
      this.mysql = repo;
      const [dbPlans, dbUsers, dbProfiles, dbOrders, dbEnts, dbGifts] = await Promise.all([
        repo.loadActivePlans(),
        repo.loadAllUsers(),
        repo.loadAllChildProfiles(),
        repo.loadAllOrders(),
        repo.loadAllEntitlements(),
        repo.loadAllGiftCodes(),
      ]);
      if (dbPlans.length > 0) this.pricingPlans = dbPlans;
      for (const u of dbUsers) this.users.set(u.id, u);
      for (const p of dbProfiles) this.childProfiles.set(p.id, p);
      for (const o of dbOrders) this.orders.set(o.id, o);
      for (const e of dbEnts) this.entitlements.set(e.id, e);
      for (const g of dbGifts) this.giftCodes.set(g.codeHash, g);

      // Ensure seeded super_admin exists in MySQL on first boot
      const admin = this.users.get('admin-seed-001');
      if (admin && !dbUsers.some((u) => u.email === admin.email)) {
        await repo.upsertUser(admin);
      }
      console.log(`StoreService: Connected to MySQL (${dbUsers.length} users, ${dbOrders.length} orders loaded).`);
    } catch (err) {
      console.error('StoreService: MySQL init failed, staying in-memory:', err);
      this.mysql = null;
    }
  }

  async onModuleDestroy(): Promise<void> {
    if (this.mysql) await this.mysql.close();
  }

  persistUser(user: UserRecord): void {
    this.users.set(user.id, user);
    this.mysql?.upsertUser(user).catch((e) => console.error('MySQL upsertUser:', e));
  }

  persistChildProfile(profile: ChildProfileRecord): void {
    this.childProfiles.set(profile.id, profile);
    this.mysql?.insertChildProfile(profile).catch((e) => console.error('MySQL insertChildProfile:', e));
  }

  persistOrder(order: OrderRecord): void {
    this.orders.set(order.id, order);
    this.mysql?.insertOrder(order).catch((e) => console.error('MySQL insertOrder:', e));
  }

  persistPayment(payment: PaymentRecord): void {
    this.payments.set(payment.razorpayPaymentId, payment);
    this.mysql?.insertPayment(payment).catch((e) => console.error('MySQL insertPayment:', e));
  }

  persistEntitlement(ent: EntitlementRecord): void {
    this.entitlements.set(ent.id, ent);
    this.mysql?.insertEntitlement(ent).catch((e) => console.error('MySQL insertEntitlement:', e));
  }

  persistGiftCode(gift: GiftCodeRecord): void {
    this.giftCodes.set(gift.codeHash, gift);
    this.mysql?.upsertGiftCode(gift).catch((e) => console.error('MySQL upsertGiftCode:', e));
  }

  persistPlanUpdate(plan: PricingPlanRecord): void {
    this.mysql?.updatePlan(plan).catch((e) => console.error('MySQL updatePlan:', e));
  }

  persistSoftDeleteUser(userId: string): void {
    this.mysql?.softDeleteUser(userId).catch((e) => console.error('MySQL softDeleteUser:', e));
  }

  private seedPricingPlans(): PricingPlanRecord[] {
    return [
      {
        code: 'free_starter',
        name: 'Starter (Free)',
        tier: 'free',
        billingType: 'free',
        durationDays: null,
        maxChildProfiles: 1,
        amountPaise: 0,
        currency: 'INR',
        includesVoiceStudio: false,
        includesPdfs: false,
        includesFutureUpdates: false,
        moduleScope: 'free_sample',
        isEarlyBird: false,
        isActive: true,
        displayOrder: 0,
      },
      {
        code: 'pass_3m',
        name: '3-Month Trial Pass',
        tier: 'good',
        billingType: 'one_time',
        durationDays: 90,
        maxChildProfiles: 1,
        amountPaise: 14900,
        currency: 'INR',
        includesVoiceStudio: true,
        includesPdfs: false,
        includesFutureUpdates: false,
        moduleScope: 'all',
        isEarlyBird: false,
        isActive: true,
        displayOrder: 1,
      },
      {
        code: 'annual_launch',
        name: 'Annual Family Pass (Launch)',
        tier: 'better',
        billingType: 'annual',
        durationDays: 365,
        maxChildProfiles: 3,
        amountPaise: 29900,
        currency: 'INR',
        includesVoiceStudio: true,
        includesPdfs: true,
        includesFutureUpdates: false,
        moduleScope: 'all',
        isEarlyBird: true,
        isActive: true,
        displayOrder: 2,
      },
      {
        code: 'annual_regular',
        name: 'Annual Family Pass',
        tier: 'better',
        billingType: 'annual',
        durationDays: 365,
        maxChildProfiles: 3,
        amountPaise: 39900,
        currency: 'INR',
        includesVoiceStudio: true,
        includesPdfs: true,
        includesFutureUpdates: false,
        moduleScope: 'all',
        isEarlyBird: false,
        isActive: true,
        displayOrder: 3,
      },
      {
        code: 'lifetime_early',
        name: 'Founding Lifetime (7-Day Offer)',
        tier: 'best',
        billingType: 'one_time',
        durationDays: null,
        maxChildProfiles: 3,
        amountPaise: 79900,
        currency: 'INR',
        includesVoiceStudio: true,
        includesPdfs: true,
        includesFutureUpdates: true,
        moduleScope: 'all',
        isEarlyBird: true,
        isActive: true,
        displayOrder: 4,
      },
      {
        code: 'lifetime_regular',
        name: 'Founding Lifetime Pass',
        tier: 'best',
        billingType: 'one_time',
        durationDays: null,
        maxChildProfiles: 3,
        amountPaise: 99900,
        currency: 'INR',
        includesVoiceStudio: true,
        includesPdfs: true,
        includesFutureUpdates: true,
        moduleScope: 'all',
        isEarlyBird: false,
        isActive: true,
        displayOrder: 5,
      },
      {
        code: 'pack_mythology_199',
        name: 'Mythology Pack (Downsell)',
        tier: 'downsell',
        billingType: 'one_time',
        durationDays: null,
        maxChildProfiles: 1,
        amountPaise: 19900,
        currency: 'INR',
        includesVoiceStudio: false,
        includesPdfs: false,
        includesFutureUpdates: false,
        moduleScope: 'mythology',
        isEarlyBird: false,
        isActive: true,
        displayOrder: 10,
      },
      {
        code: 'pack_nature_199',
        name: 'Nature Pack (Downsell)',
        tier: 'downsell',
        billingType: 'one_time',
        durationDays: null,
        maxChildProfiles: 1,
        amountPaise: 19900,
        currency: 'INR',
        includesVoiceStudio: false,
        includesPdfs: false,
        includesFutureUpdates: false,
        moduleScope: 'nature',
        isEarlyBird: false,
        isActive: true,
        displayOrder: 11,
      },
    ];
  }

  private loadPackManifests(): PackManifestRecord[] {
    const manifestPath = path.resolve(__dirname, '../../content/dist/manifest.json');
    if (fs.existsSync(manifestPath)) {
      const parsed = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
      return parsed.packs.map((p: Record<string, unknown>) => ({
        packId: String(p.pack_id),
        version: String(p.version),
        schemaVersion: Number(p.schema_version),
        itemCount: Number(p.item_count),
        freeSampleCount: Number(p.free_sample_count),
        contentHash: String(p.content_hash),
        jsonSizeBytes: Number(p.json_size_bytes),
        cdnUrl: String(p.cdn_url),
        publishedAt: String(p.published_at),
      }));
    }
    return [];
  }

  private loadDefaultHabits(): DefaultHabitRecord[] {
    const habitsPath = path.resolve(__dirname, '../../content/packs/habits/default_habits.json');
    if (fs.existsSync(habitsPath)) {
      return JSON.parse(fs.readFileSync(habitsPath, 'utf8')) as DefaultHabitRecord[];
    }
    return [];
  }

  private seedDemoGiftCode(): void {
    const demoCode = normalizeGiftCode('BALKADAM-2026-DEMO');
    const hash = sha256Hex(demoCode);
    this.giftCodes.set(hash, {
      id: 'gift-demo-001',
      codeHash: hash,
      planCode: 'annual_regular',
      senderOrderRef: 'WEB-GIFT-BOX-0001',
      greetingMessage: 'Happy Birthday! Welcome to BalKadam!',
      status: 'unused',
      redeemedByUserId: null,
      redeemedAt: null,
      expiresAt: '2028-12-31T23:59:59Z',
      createdAt: new Date().toISOString(),
    });
  }

  private seedDefaultAdmin(): void {
    const now = new Date().toISOString();
    this.users.set('admin-seed-001', {
      id: 'admin-seed-001',
      phone: null,
      email: APP_CONFIG.adminEmail.trim().toLowerCase(),
      displayName: 'Super Admin',
      passwordHash: hashPassword(APP_CONFIG.adminPassword),
      role: 'super_admin',
      authProvider: 'password',
      dpdpConsentAccepted: true,
      dpdpConsentVersion: APP_CONFIG.dpdpPolicyVersion,
      dpdpConsentAt: now,
      trialStartedAt: now,
      trialEndsAt: now,
      status: 'active',
      createdAt: now,
    });
  }
}
