import dotenv from 'dotenv';
if (process.env.NODE_ENV !== 'test') {
  dotenv.config();
}

export const APP_CONFIG = {
  port: Number(process.env.PORT ?? 3000),
  nodeEnv: process.env.NODE_ENV ?? 'development',
  dbHost: process.env.DB_HOST ?? '',
  dbPort: Number(process.env.DB_PORT ?? 3306),
  dbUser: process.env.DB_USER ?? 'root',
  dbPassword: process.env.DB_PASSWORD ?? '',
  dbName: process.env.DB_NAME ?? 'bharat_sanskar',
  jwtSecret:
    process.env.JWT_SECRET ??
    'dev-only-balkadam-offline-token-secret-change-in-prod',
  dpdpPolicyVersion: process.env.DPDP_POLICY_VERSION ?? '1.0',
  razorpayKeyId: process.env.RAZORPAY_KEY_ID ?? 'rzp_test_placeholder',
  razorpayKeySecret:
    process.env.RAZORPAY_KEY_SECRET ?? 'dev_razorpay_key_secret',
  razorpayWebhookSecret:
    process.env.RAZORPAY_WEBHOOK_SECRET ?? 'dev_razorpay_webhook_secret',
  // Google Sign-In (OAuth 2.0 Web Client ID from Google Cloud Console)
  googleClientId: process.env.GOOGLE_CLIENT_ID ?? '',
  // OTP SMS Provider (e.g., MSG91 / 2Factor)
  smsProvider: process.env.SMS_PROVIDER ?? 'dev_log',
  smsApiKey: process.env.SMS_API_KEY ?? '',
  // GST / Invoice Supplier Details (Optional while company registration is pending)
  supplierName: process.env.SUPPLIER_NAME ?? 'BalKadam (Pre-Registration)',
  supplierGstin: process.env.SUPPLIER_GSTIN ?? '',
  supplierHsnSac: process.env.SUPPLIER_HSN_SAC ?? '998314',
  supplierAddress: process.env.SUPPLIER_ADDRESS ?? 'India',
  // Seeded Admin Account (CHANGE password immediately in production .env!)
  adminEmail: process.env.ADMIN_EMAIL ?? 'admin@balkadam.vibears.in',
  adminPassword: process.env.ADMIN_PASSWORD ?? 'Admin@12345',
  trialDays: 7,
  upgrade3mToAnnualWindowDays: 30,
  upgradeAnnualToLifetimeWindowDays: 60,
};
