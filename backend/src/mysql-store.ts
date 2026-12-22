import crypto from 'node:crypto';
import mysql, { type Pool, type RowDataPacket } from 'mysql2/promise';
import { APP_CONFIG } from './config';
import type {
  ChildProfileRecord,
  EntitlementRecord,
  OrderRecord,
  PaymentRecord,
  PricingPlanRecord,
  UserRecord,
} from './types';

export interface MysqlConfig {
  host: string;
  port: number;
  user: string;
  password: string;
  database: string;
}

/**
 * Production MySQL 8 adapter matching backend/sql/001_schema.sql.
 * Automatically activated when DB_HOST is set in .env; otherwise StoreService uses in-memory mode.
 */
export class MysqlRepository {
  private readonly pool: Pool;

  constructor(cfg: MysqlConfig) {
    const isLocalHost = cfg.host === '127.0.0.1' || cfg.host === 'localhost';
    this.pool = mysql.createPool({
      host: cfg.host,
      port: cfg.port,
      user: cfg.user,
      password: cfg.password,
      database: cfg.database,
      waitForConnections: true,
      connectionLimit: 10,
      timezone: 'Z',
      // Local MySQL 8 uses caching_sha2_password without TLS on loopback
      ...(isLocalHost ? { allowPublicKeyRetrieval: true } : {}),
    });
  }

  async ping(): Promise<boolean> {
    const [rows] = await this.pool.query<RowDataPacket[]>('SELECT 1 AS ok');
    return rows.length > 0;
  }

  async close(): Promise<void> {
    await this.pool.end();
  }

  async upsertUser(user: UserRecord): Promise<void> {
    await this.pool.execute(
      `INSERT INTO users (
        id, phone, email, display_name, password_hash, role, auth_provider,
        dpdp_consent_accepted, dpdp_consent_version, dpdp_consent_at,
        trial_started_at, trial_ends_at, status
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON DUPLICATE KEY UPDATE
        phone = VALUES(phone),
        email = VALUES(email),
        display_name = VALUES(display_name),
        password_hash = VALUES(password_hash),
        role = VALUES(role),
        dpdp_consent_accepted = VALUES(dpdp_consent_accepted),
        dpdp_consent_version = VALUES(dpdp_consent_version),
        dpdp_consent_at = VALUES(dpdp_consent_at),
        status = VALUES(status)`,
      [
        user.id,
        user.phone,
        user.email,
        user.displayName,
        user.passwordHash,
        user.role,
        user.authProvider,
        user.dpdpConsentAccepted ? 1 : 0,
        user.dpdpConsentVersion,
        this.toMysqlDatetime(user.dpdpConsentAt),
        this.toMysqlDatetime(user.trialStartedAt),
        this.toMysqlDatetime(user.trialEndsAt),
        user.status,
      ],
    );
  }

  async getActiveUserById(userId: string): Promise<UserRecord | null> {
    const [rows] = await this.pool.execute<RowDataPacket[]>(
      `SELECT * FROM users WHERE id = ? AND status = 'active' LIMIT 1`,
      [userId],
    );
    if (rows.length === 0) return null;
    const r = rows[0];
    return {
      id: r.id,
      phone: r.phone,
      email: r.email,
      displayName: r.display_name,
      passwordHash: r.password_hash ?? null,
      role: r.role ?? 'parent',
      authProvider: r.auth_provider,
      dpdpConsentAccepted: Boolean(r.dpdp_consent_accepted),
      dpdpConsentVersion: r.dpdp_consent_version,
      dpdpConsentAt: new Date(r.dpdp_consent_at).toISOString(),
      trialStartedAt: new Date(r.trial_started_at).toISOString(),
      trialEndsAt: new Date(r.trial_ends_at).toISOString(),
      status: r.status,
      createdAt: new Date(r.created_at).toISOString(),
    };
  }

  async insertChildProfile(p: ChildProfileRecord): Promise<void> {
    await this.pool.execute(
      `INSERT INTO child_profiles (
        id, user_id, nickname, avatar_key, age_zone, manual_zone_override, preferred_lang, is_active
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        p.id,
        p.userId,
        p.nickname,
        p.avatarKey,
        p.ageZone,
        p.manualZoneOverride ? 1 : 0,
        p.preferredLang,
        p.isActive ? 1 : 0,
      ],
    );
  }

  async insertOrder(o: OrderRecord): Promise<void> {
    await this.pool.execute(
      `INSERT INTO orders (
        id, user_id, plan_code, razorpay_order_id, billing_channel,
        gross_amount_paise, upgrade_credit_paise, net_payable_paise,
        gst_amount_paise, currency, auto_pay_requested, status, invoice_number
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON DUPLICATE KEY UPDATE
        status = VALUES(status),
        invoice_number = VALUES(invoice_number)`,
      [
        o.id,
        o.userId,
        o.planCode,
        o.razorpayOrderId,
        o.billingChannel,
        o.grossAmountPaise,
        o.upgradeCreditPaise,
        o.netPayablePaise,
        o.gstAmountPaise,
        o.currency,
        o.autoPayRequested ? 1 : 0,
        o.status,
        o.invoiceNumber,
      ],
    );
  }

  async insertPayment(p: PaymentRecord): Promise<void> {
    await this.pool.execute(
      `INSERT IGNORE INTO payments (
        id, order_id, razorpay_payment_id, razorpay_signature, signature_verified,
        method, upi_flow, amount_paise, status, webhook_event_id
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        p.id || crypto.randomUUID(),
        p.orderId,
        p.razorpayPaymentId,
        p.razorpaySignature,
        p.signatureVerified ? 1 : 0,
        p.method,
        p.upiFlow,
        p.amountPaise,
        p.status,
        p.webhookEventId,
      ],
    );
  }

  async insertEntitlement(e: EntitlementRecord): Promise<void> {
    await this.pool.execute(
      `INSERT INTO entitlements (
        id, user_id, plan_code, source_order_id, module_scope, max_child_profiles,
        includes_voice_studio, includes_pdfs, includes_future_updates, starts_at, expires_at, status
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        e.id,
        e.userId,
        e.planCode,
        e.sourceOrderId,
        e.moduleScope,
        e.maxChildProfiles,
        e.includesVoiceStudio ? 1 : 0,
        e.includesPdfs ? 1 : 0,
        e.includesFutureUpdates ? 1 : 0,
        this.toMysqlDatetime(e.startsAt),
        e.expiresAt ? this.toMysqlDatetime(e.expiresAt) : null,
        e.status,
      ],
    );
  }

  async loadActivePlans(): Promise<PricingPlanRecord[]> {
    const [rows] = await this.pool.query<RowDataPacket[]>(
      'SELECT * FROM pricing_plans WHERE is_active = 1 ORDER BY display_order ASC',
    );
    return rows.map((r) => ({
      code: r.code,
      name: r.name,
      tier: r.tier,
      billingType: r.billing_type,
      durationDays: r.duration_days,
      maxChildProfiles: r.max_child_profiles,
      amountPaise: r.amount_paise,
      currency: r.currency,
      includesVoiceStudio: Boolean(r.includes_voice_studio),
      includesPdfs: Boolean(r.includes_pdfs),
      includesFutureUpdates: Boolean(r.includes_future_updates),
      moduleScope: r.module_scope,
      isEarlyBird: Boolean(r.is_early_bird),
      isActive: Boolean(r.is_active),
      displayOrder: r.display_order,
    }));
  }

  async loadAllUsers(): Promise<UserRecord[]> {
    const [rows] = await this.pool.query<RowDataPacket[]>('SELECT * FROM users');
    return rows.map((r) => ({
      id: r.id,
      phone: r.phone,
      email: r.email,
      displayName: r.display_name,
      passwordHash: r.password_hash ?? null,
      role: r.role ?? 'parent',
      authProvider: r.auth_provider,
      dpdpConsentAccepted: Boolean(r.dpdp_consent_accepted),
      dpdpConsentVersion: r.dpdp_consent_version,
      dpdpConsentAt: new Date(r.dpdp_consent_at).toISOString(),
      trialStartedAt: new Date(r.trial_started_at).toISOString(),
      trialEndsAt: new Date(r.trial_ends_at).toISOString(),
      status: r.status,
      createdAt: new Date(r.created_at).toISOString(),
    }));
  }

  async loadAllChildProfiles(): Promise<ChildProfileRecord[]> {
    const [rows] = await this.pool.query<RowDataPacket[]>(
      'SELECT * FROM child_profiles WHERE is_active = 1',
    );
    return rows.map((r) => ({
      id: r.id,
      userId: r.user_id,
      nickname: r.nickname,
      avatarKey: r.avatar_key,
      ageZone: r.age_zone,
      manualZoneOverride: Boolean(r.manual_zone_override),
      preferredLang: r.preferred_lang,
      isActive: Boolean(r.is_active),
      createdAt: new Date(r.created_at).toISOString(),
    }));
  }

  async loadAllOrders(): Promise<OrderRecord[]> {
    const [rows] = await this.pool.query<RowDataPacket[]>('SELECT * FROM orders');
    return rows.map((r) => ({
      id: r.id,
      userId: r.user_id,
      planCode: r.plan_code,
      razorpayOrderId: r.razorpay_order_id,
      billingChannel: r.billing_channel,
      grossAmountPaise: Number(r.gross_amount_paise),
      upgradeCreditPaise: Number(r.upgrade_credit_paise),
      netPayablePaise: Number(r.net_payable_paise),
      gstAmountPaise: Number(r.gst_amount_paise),
      currency: r.currency,
      autoPayRequested: Boolean(r.auto_pay_requested),
      status: r.status,
      invoiceNumber: r.invoice_number ?? null,
      createdAt: new Date(r.created_at).toISOString(),
      updatedAt: new Date(r.updated_at).toISOString(),
    }));
  }

  async loadAllEntitlements(): Promise<EntitlementRecord[]> {
    const [rows] = await this.pool.query<RowDataPacket[]>('SELECT * FROM entitlements');
    return rows.map((r) => ({
      id: r.id,
      userId: r.user_id,
      planCode: r.plan_code,
      sourceOrderId: r.source_order_id ?? null,
      moduleScope: r.module_scope,
      maxChildProfiles: Number(r.max_child_profiles),
      includesVoiceStudio: Boolean(r.includes_voice_studio),
      includesPdfs: Boolean(r.includes_pdfs),
      includesFutureUpdates: Boolean(r.includes_future_updates),
      startsAt: new Date(r.starts_at).toISOString(),
      expiresAt: r.expires_at ? new Date(r.expires_at).toISOString() : null,
      status: r.status,
      createdAt: new Date(r.created_at).toISOString(),
    }));
  }

  async loadAllPlans(): Promise<PricingPlanRecord[]> {
    return this.loadActivePlans();
  }

  async updatePlan(plan: PricingPlanRecord): Promise<void> {
    await this.pool.execute(
      'UPDATE pricing_plans SET amount_paise = ?, is_active = ? WHERE code = ?',
      [plan.amountPaise, plan.isActive ? 1 : 0, plan.code],
    );
  }

  async upsertGiftCode(g: {
    id: string;
    codeHash: string;
    planCode: string;
    senderOrderRef: string | null;
    greetingMessage: string | null;
    status: string;
    redeemedByUserId: string | null;
    redeemedAt: string | null;
    expiresAt: string | null;
  }): Promise<void> {
    await this.pool.execute(
      `INSERT INTO gift_codes (
        id, code_hash, plan_code, sender_order_ref, greeting_message, status,
        redeemed_by_user_id, redeemed_at, expires_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON DUPLICATE KEY UPDATE
        status = VALUES(status),
        redeemed_by_user_id = VALUES(redeemed_by_user_id),
        redeemed_at = VALUES(redeemed_at)`,
      [
        g.id,
        g.codeHash,
        g.planCode,
        g.senderOrderRef,
        g.greetingMessage,
        g.status,
        g.redeemedByUserId,
        g.redeemedAt ? this.toMysqlDatetime(g.redeemedAt) : null,
        g.expiresAt ? this.toMysqlDatetime(g.expiresAt) : null,
      ],
    );
  }

  async loadAllGiftCodes(): Promise<
    Array<{
      id: string;
      codeHash: string;
      planCode: string;
      senderOrderRef: string | null;
      greetingMessage: string | null;
      status: 'unused' | 'redeemed' | 'expired' | 'revoked';
      redeemedByUserId: string | null;
      redeemedAt: string | null;
      expiresAt: string | null;
      createdAt: string;
    }>
  > {
    const [rows] = await this.pool.query<RowDataPacket[]>('SELECT * FROM gift_codes');
    return rows.map((r) => ({
      id: r.id,
      codeHash: r.code_hash,
      planCode: r.plan_code,
      senderOrderRef: r.sender_order_ref ?? null,
      greetingMessage: r.greeting_message ?? null,
      status: r.status,
      redeemedByUserId: r.redeemed_by_user_id ?? null,
      redeemedAt: r.redeemed_at ? new Date(r.redeemed_at).toISOString() : null,
      expiresAt: r.expires_at ? new Date(r.expires_at).toISOString() : null,
      createdAt: new Date(r.created_at).toISOString(),
    }));
  }

  async softDeleteUser(userId: string): Promise<void> {
    await this.pool.execute(
      `UPDATE users SET status = 'deleted', phone = NULL, email = NULL, display_name = NULL WHERE id = ?`,
      [userId],
    );
    await this.pool.execute('DELETE FROM child_profiles WHERE user_id = ?', [userId]);
    await this.pool.execute('DELETE FROM entitlements WHERE user_id = ?', [userId]);
  }

  private toMysqlDatetime(iso: string): string {
    return new Date(iso).toISOString().slice(0, 19).replace('T', ' ');
  }
}

export function createMysqlFromEnv(): MysqlRepository | null {
  const host = APP_CONFIG.dbHost.trim();
  if (!host) return null;
  return new MysqlRepository({
    host,
    port: APP_CONFIG.dbPort,
    user: APP_CONFIG.dbUser,
    password: APP_CONFIG.dbPassword,
    database: APP_CONFIG.dbName,
  });
}
