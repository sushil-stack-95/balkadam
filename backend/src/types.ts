export type AgeZone = '1_2' | '3_4' | '5_6';
export type Lang = 'hi' | 'en';
export type PlanTier = 'free' | 'good' | 'better' | 'best' | 'downsell';
export type BillingChannel = 'web_upi' | 'play_alt_billing' | 'gift_redeem';

export type UserRole =
  | 'parent'
  | 'content_manager'
  | 'support'
  | 'finance_viewer'
  | 'super_admin';

export interface UserRecord {
  id: string;
  phone: string | null;
  email: string | null;
  displayName: string | null;
  passwordHash: string | null;
  role: UserRole;
  authProvider: 'phone_otp' | 'google' | 'email_otp' | 'password';
  dpdpConsentAccepted: boolean;
  dpdpConsentVersion: string;
  dpdpConsentAt: string;
  trialStartedAt: string;
  trialEndsAt: string;
  status: 'active' | 'deletion_pending' | 'deleted';
  createdAt: string;
}

export interface AuditLogRecord {
  id: string;
  actorUserId: string;
  actorRole: UserRole;
  action: string;
  targetType: string | null;
  targetId: string | null;
  meta: Record<string, unknown> | null;
  createdAt: string;
}

export interface ChildProfileRecord {
  id: string;
  userId: string;
  nickname: string;
  avatarKey: string;
  ageZone: AgeZone;
  manualZoneOverride: boolean;
  preferredLang: Lang;
  isActive: boolean;
  createdAt: string;
}

export interface PricingPlanRecord {
  code: string;
  name: string;
  tier: PlanTier;
  billingType: 'free' | 'one_time' | 'annual';
  durationDays: number | null;
  maxChildProfiles: number;
  amountPaise: number;
  currency: 'INR';
  includesVoiceStudio: boolean;
  includesPdfs: boolean;
  includesFutureUpdates: boolean;
  moduleScope: string;
  isEarlyBird: boolean;
  isActive: boolean;
  displayOrder: number;
}

export interface OrderRecord {
  id: string;
  userId: string;
  planCode: string;
  razorpayOrderId: string;
  billingChannel: BillingChannel;
  grossAmountPaise: number;
  upgradeCreditPaise: number;
  netPayablePaise: number;
  gstAmountPaise: number;
  currency: 'INR';
  autoPayRequested: boolean;
  status: 'created' | 'paid' | 'failed' | 'refunded';
  invoiceNumber: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface PaymentRecord {
  id: string;
  orderId: string;
  razorpayPaymentId: string;
  razorpaySignature: string | null;
  signatureVerified: boolean;
  method: string | null;
  upiFlow: string | null;
  amountPaise: number;
  status: 'authorized' | 'captured' | 'failed' | 'refunded';
  webhookEventId: string | null;
  createdAt: string;
}

export interface EntitlementRecord {
  id: string;
  userId: string;
  planCode: string;
  sourceOrderId: string | null;
  moduleScope: string;
  maxChildProfiles: number;
  includesVoiceStudio: boolean;
  includesPdfs: boolean;
  includesFutureUpdates: boolean;
  startsAt: string;
  expiresAt: string | null;
  status: 'active' | 'expired' | 'revoked';
  createdAt: string;
}

export interface GiftCodeRecord {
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
}

export interface PackManifestRecord {
  packId: string;
  version: string;
  schemaVersion: number;
  itemCount: number;
  freeSampleCount: number;
  contentHash: string;
  jsonSizeBytes: number;
  cdnUrl: string;
  publishedAt: string;
}

export interface DefaultHabitRecord {
  id: string;
  slot: 'morning' | 'afternoon' | 'evening' | 'bedtime';
  title: { hi: string; en: string };
  icon_key: string;
  is_free_starter: boolean;
  display_order: number;
}
