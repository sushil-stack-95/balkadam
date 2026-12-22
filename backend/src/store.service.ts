import { Injectable } from '@nestjs/common';
import fs from 'node:fs';
import path from 'node:path';
import { APP_CONFIG } from './config';
import { hashPassword, sha256Hex, normalizeGiftCode } from './crypto.util';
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
export class StoreService {
  readonly users = new Map<string, UserRecord>();
  readonly childProfiles = new Map<string, ChildProfileRecord>();
  readonly orders = new Map<string, OrderRecord>();
  readonly payments = new Map<string, PaymentRecord>();
  readonly entitlements = new Map<string, EntitlementRecord>();
  readonly giftCodes = new Map<string, GiftCodeRecord>();
  readonly auditLogs: AuditLogRecord[] = [];
  readonly processedWebhookIds = new Set<string>();
  readonly pricingPlans: PricingPlanRecord[];
  readonly packManifests: PackManifestRecord[];
  readonly defaultHabits: DefaultHabitRecord[];

  constructor() {
    this.pricingPlans = this.seedPricingPlans();
    this.packManifests = this.loadPackManifests();
    this.defaultHabits = this.loadDefaultHabits();
    this.seedDemoGiftCode();
    this.seedDefaultAdmin();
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
