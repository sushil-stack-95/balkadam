-- BalKadam — Kids Learning & Sanskar (1-6 Saal)
-- MySQL 8.0+ Lean Server Database Schema (v2.0)
-- RULE: Only registrations, Razorpay billing, entitlements & default master data live here.
-- Habit logs, stars, streaks, game scores, PDFs & Voice Studio recordings stay on-device.

SET NAMES utf8mb4;
SET time_zone = '+00:00';

-- 1. Parent & Admin Accounts (RBAC + DPDP Act 2023 Consent Audit)
CREATE TABLE IF NOT EXISTS users (
  id CHAR(36) PRIMARY KEY,
  phone VARCHAR(20) UNIQUE NULL,
  email VARCHAR(191) UNIQUE NULL,
  display_name VARCHAR(100) NULL,
  password_hash VARCHAR(255) NULL, -- scrypt salt:hash (used for web/admin login without SMS OTP)
  role ENUM('parent', 'content_manager', 'support', 'finance_viewer', 'super_admin') NOT NULL DEFAULT 'parent',
  auth_provider ENUM('phone_otp', 'google', 'email_otp', 'password') NOT NULL DEFAULT 'phone_otp',
  dpdp_consent_accepted TINYINT(1) NOT NULL DEFAULT 0,
  dpdp_consent_version VARCHAR(20) NOT NULL DEFAULT '1.0',
  dpdp_consent_at DATETIME NULL,
  trial_started_at DATETIME NULL,
  trial_ends_at DATETIME NULL,
  status ENUM('active', 'deletion_pending', 'deleted') NOT NULL DEFAULT 'active',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_users_status (status),
  INDEX idx_users_role (role)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 1b. Admin RBAC Audit Logs
CREATE TABLE IF NOT EXISTS admin_audit_logs (
  id CHAR(36) PRIMARY KEY,
  actor_user_id CHAR(36) NOT NULL,
  actor_role VARCHAR(32) NOT NULL,
  action VARCHAR(80) NOT NULL,
  target_type VARCHAR(40) NULL,
  target_id VARCHAR(80) NULL,
  meta JSON NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_audit_actor (actor_user_id),
  INDEX idx_audit_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Minimal Child Profiles (No full name, DOB, school, photo, or GPS)
CREATE TABLE IF NOT EXISTS child_profiles (
  id CHAR(36) PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  nickname VARCHAR(40) NOT NULL,
  avatar_key VARCHAR(40) NOT NULL DEFAULT 'lotus_cub',
  age_zone ENUM('1_2', '3_4', '5_6') NOT NULL,
  manual_zone_override TINYINT(1) NOT NULL DEFAULT 0,
  preferred_lang ENUM('hi', 'en') NOT NULL DEFAULT 'hi',
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_child_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_child_user (user_id, is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. Structured Pricing Plans (Server-Side Source of Truth)
CREATE TABLE IF NOT EXISTS pricing_plans (
  code VARCHAR(40) PRIMARY KEY,
  name VARCHAR(80) NOT NULL,
  tier ENUM('free', 'good', 'better', 'best', 'downsell') NOT NULL,
  billing_type ENUM('free', 'one_time', 'annual') NOT NULL,
  duration_days INT NULL, -- NULL = lifetime / forever
  max_child_profiles TINYINT NOT NULL DEFAULT 1,
  amount_paise INT NOT NULL, -- Incl. 18% GST
  currency CHAR(3) NOT NULL DEFAULT 'INR',
  includes_voice_studio TINYINT(1) NOT NULL DEFAULT 0,
  includes_pdfs TINYINT(1) NOT NULL DEFAULT 0,
  includes_future_updates TINYINT(1) NOT NULL DEFAULT 0,
  module_scope VARCHAR(80) NOT NULL DEFAULT 'all', -- 'all', 'mythology', 'nature'
  is_early_bird TINYINT(1) NOT NULL DEFAULT 0,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  display_order INT NOT NULL DEFAULT 0,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. Orders (Created server-side before Razorpay Checkout)
CREATE TABLE IF NOT EXISTS orders (
  id CHAR(36) PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  plan_code VARCHAR(40) NOT NULL,
  razorpay_order_id VARCHAR(64) UNIQUE NULL,
  billing_channel ENUM('web_upi', 'play_alt_billing', 'gift_redeem') NOT NULL DEFAULT 'play_alt_billing',
  gross_amount_paise INT NOT NULL,
  upgrade_credit_paise INT NOT NULL DEFAULT 0,
  net_payable_paise INT NOT NULL,
  gst_amount_paise INT NOT NULL DEFAULT 0,
  currency CHAR(3) NOT NULL DEFAULT 'INR',
  auto_pay_requested TINYINT(1) NOT NULL DEFAULT 0,
  status ENUM('created', 'paid', 'failed', 'refunded') NOT NULL DEFAULT 'created',
  invoice_number VARCHAR(40) UNIQUE NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_orders_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE RESTRICT,
  CONSTRAINT fk_orders_plan FOREIGN KEY (plan_code) REFERENCES pricing_plans(code),
  INDEX idx_orders_user (user_id, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Razorpay Payments & Webhook Events (Idempotent)
CREATE TABLE IF NOT EXISTS payments (
  id CHAR(36) PRIMARY KEY,
  order_id CHAR(36) NOT NULL,
  razorpay_payment_id VARCHAR(64) UNIQUE NOT NULL,
  razorpay_signature VARCHAR(128) NULL,
  signature_verified TINYINT(1) NOT NULL DEFAULT 0,
  method VARCHAR(32) NULL, -- 'upi', 'card', 'netbanking'
  upi_flow VARCHAR(32) NULL, -- 'intent', 'qr', 'collect', 'autopay'
  amount_paise INT NOT NULL,
  status ENUM('authorized', 'captured', 'failed', 'refunded') NOT NULL,
  webhook_event_id VARCHAR(80) UNIQUE NULL,
  raw_meta JSON NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_payments_order FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. User Entitlements (Cross-device source of truth + offline token base)
CREATE TABLE IF NOT EXISTS entitlements (
  id CHAR(36) PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  plan_code VARCHAR(40) NOT NULL,
  source_order_id CHAR(36) NULL,
  module_scope VARCHAR(80) NOT NULL DEFAULT 'all',
  max_child_profiles TINYINT NOT NULL DEFAULT 1,
  includes_voice_studio TINYINT(1) NOT NULL DEFAULT 0,
  includes_pdfs TINYINT(1) NOT NULL DEFAULT 0,
  includes_future_updates TINYINT(1) NOT NULL DEFAULT 0,
  starts_at DATETIME NOT NULL,
  expires_at DATETIME NULL, -- NULL = Lifetime
  status ENUM('active', 'expired', 'revoked') NOT NULL DEFAULT 'active',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_ent_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_ent_plan FOREIGN KEY (plan_code) REFERENCES pricing_plans(code),
  CONSTRAINT fk_ent_order FOREIGN KEY (source_order_id) REFERENCES orders(id) ON DELETE SET NULL,
  INDEX idx_ent_user_status (user_id, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. Single-Use Gift Codes (For external website Gift Box / Voucher redemptions)
CREATE TABLE IF NOT EXISTS gift_codes (
  id CHAR(36) PRIMARY KEY,
  code_hash CHAR(64) UNIQUE NOT NULL, -- SHA-256 of normalized uppercase code
  plan_code VARCHAR(40) NOT NULL,
  sender_order_ref VARCHAR(80) NULL,
  greeting_message VARCHAR(200) NULL,
  status ENUM('unused', 'redeemed', 'expired', 'revoked') NOT NULL DEFAULT 'unused',
  redeemed_by_user_id CHAR(36) NULL,
  redeemed_at DATETIME NULL,
  expires_at DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_gift_plan FOREIGN KEY (plan_code) REFERENCES pricing_plans(code),
  CONSTRAINT fk_gift_user FOREIGN KEY (redeemed_by_user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 8. Default Content Pack Manifests (Served to Flutter Pack Manager)
CREATE TABLE IF NOT EXISTS default_content_manifests (
  pack_id VARCHAR(50) NOT NULL,
  version VARCHAR(20) NOT NULL,
  schema_version INT NOT NULL DEFAULT 2,
  lang VARCHAR(10) NOT NULL DEFAULT 'all', -- 'all', 'hi', 'en'
  cdn_url VARCHAR(500) NOT NULL,
  content_hash CHAR(64) NOT NULL, -- SHA-256 hex
  size_bytes BIGINT NOT NULL,
  is_free_sample TINYINT(1) NOT NULL DEFAULT 0,
  min_app_version VARCHAR(20) NOT NULL DEFAULT '1.0.0',
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  published_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (pack_id, version, lang)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 9. Default Sanskar Habit Templates (Synced to device SQLite as starter defaults)
CREATE TABLE IF NOT EXISTS default_habits_master (
  id VARCHAR(50) PRIMARY KEY,
  slot ENUM('morning', 'afternoon', 'evening', 'bedtime') NOT NULL,
  title_hi VARCHAR(120) NOT NULL,
  title_en VARCHAR(120) NOT NULL,
  icon_key VARCHAR(40) NOT NULL,
  is_free_starter TINYINT(1) NOT NULL DEFAULT 0,
  display_order INT NOT NULL DEFAULT 0,
  is_active TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 10. Global App Config & Feature Flags
CREATE TABLE IF NOT EXISTS app_config (
  config_key VARCHAR(80) PRIMARY KEY,
  config_value JSON NOT NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
