process.env.NODE_ENV = 'test';
import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import { test } from 'node:test';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const { StoreService } = require('../dist/store.service.js');
const { ApiService } = require('../dist/api.service.js');
const { OtpService } = require('../dist/otp.service.js');
const { VoiceService } = require('../dist/voice.service.js');
const { APP_CONFIG } = require('../dist/config.js');
const { verifyJwtHs256 } = require('../dist/crypto.util.js');

function setup() {
  const store = new StoreService();
  const api = new ApiService(store);
  const otp = new OtpService();
  return { store, api, otp };
}

test('rejects registration without DPDP consent and grants 7-day preview with consent', () => {
  const { api } = setup();
  assert.throws(
    () => api.registerParent({ phone: '+919876543210', dpdpConsentAccepted: false }),
    /DPDP Act 2023/,
  );

  const res = api.registerParent({ phone: '+919876543210', dpdpConsentAccepted: true });
  assert.equal(res.access.planCode, 'trial_7d');
  assert.equal(res.access.isTrialActive, true);
  assert.equal(res.access.maxChildProfiles, 3);
  assert.equal(res.access.earlyBirdLifetimeEligible, true);

  const decoded = verifyJwtHs256(res.offlineToken, APP_CONFIG.jwtSecret);
  assert.equal(decoded.typ, 'offline_entitlement');
  assert.equal(decoded.planCode, 'trial_7d');
});

test('loads content manifest & default habits from content/ single source of truth', () => {
  const { api } = setup();
  const catalog = api.getCatalogManifest();
  assert.equal(catalog.schemaVersion, 2);
  assert.equal(catalog.packs.length, 2);
  assert.equal(catalog.defaultHabits.length, 8);
});

test('Razorpay order, HMAC verification, upgrade credit (3M -> Annual -> Lifetime) & webhook idempotency', async () => {
  const { api } = setup();
  const reg = api.registerParent({ email: 'parent@example.com', dpdpConsentAccepted: true });

  // 1. Buy 3-Month Pass (₹149)
  const ord3m = await api.createRazorpayOrder(reg.user, {
    planCode: 'pass_3m',
    billingChannel: 'play_alt_billing',
  });
  assert.equal(ord3m.order.netPayablePaise, 14900);
  assert.equal(ord3m.upstreamMode, 'mock');

  const payId1 = 'pay_test_3m_001';
  const badSig = 'deadbeef';
  assert.throws(
    () =>
      api.verifyPayment(reg.user, {
        razorpayOrderId: ord3m.order.razorpayOrderId,
        razorpayPaymentId: payId1,
        razorpaySignature: badSig,
      }),
    /Invalid Razorpay payment signature/,
  );

  const goodSig1 = crypto
    .createHmac('sha256', APP_CONFIG.razorpayKeySecret)
    .update(`${ord3m.order.razorpayOrderId}|${payId1}`)
    .digest('hex');

  const verified1 = api.verifyPayment(reg.user, {
    razorpayOrderId: ord3m.order.razorpayOrderId,
    razorpayPaymentId: payId1,
    razorpaySignature: goodSig1,
    method: 'upi',
    upiFlow: 'intent',
  });
  assert.equal(verified1.status, 'paid');
  assert.equal(verified1.access.planCode, 'pass_3m');
  assert.equal(verified1.access.maxChildProfiles, 1);

  // 2. Enforce 1-kid cap on 3-Month Pass
  api.createChildProfile(reg.user, { nickname: 'Aarav', ageZone: '3_4' });
  assert.throws(
    () => api.createChildProfile(reg.user, { nickname: 'Diya', ageZone: '1_2' }),
    /up to 1 child profile/,
  );

  // 3. Upgrade 3-Month -> Annual Regular (₹399 - ₹149 credit = ₹250!)
  const ordAnnual = await api.createRazorpayOrder(reg.user, {
    planCode: 'annual_regular',
    autoPayRequested: false,
  });
  assert.equal(ordAnnual.order.upgradeCreditPaise, 14900);
  assert.equal(ordAnnual.order.netPayablePaise, 25000);

  // Confirm via Razorpay Webhook + test duplicate idempotency
  const webhookPayload = JSON.stringify({
    id: 'evt_webhook_001',
    event: 'payment.captured',
    payload: {
      payment: {
        entity: { id: 'pay_annual_002', order_id: ordAnnual.order.razorpayOrderId, method: 'upi' },
      },
    },
  });
  const whSig = crypto
    .createHmac('sha256', APP_CONFIG.razorpayWebhookSecret)
    .update(webhookPayload)
    .digest('hex');

  const wh1 = api.handleRazorpayWebhook(webhookPayload, whSig);
  assert.equal(wh1.status, 'paid');
  assert.equal(wh1.access.maxChildProfiles, 3);

  const wh2 = api.handleRazorpayWebhook(webhookPayload, whSig);
  assert.equal(wh2.status, 'ignored_duplicate');

  // Now 2nd sibling profile succeeds!
  api.createChildProfile(reg.user, { nickname: 'Diya', ageZone: '1_2' });
  assert.equal(api.listChildProfiles(reg.user).length, 2);
});

test('single-use Gift Code redemption and DPDP Account Deletion', () => {
  const { api } = setup();
  const reg = api.registerParent({ phone: '+919900112233', dpdpConsentAccepted: true });
  api.createChildProfile(reg.user, { nickname: 'Rohan', ageZone: '5_6' });

  const redeemed = api.redeemGiftCode(reg.user, 'balkadam-2026-demo');
  assert.equal(redeemed.redeemed, true);
  assert.equal(redeemed.access.planCode, 'annual_regular');

  assert.throws(() => api.redeemGiftCode(reg.user, 'BALKADAM-2026-DEMO'), /already redeemed/);

  const del = api.deleteAccount(reg.user);
  assert.equal(del.deleted, true);
  assert.equal(api.listChildProfiles(reg.user).length, 0);
});

test('OTP request/verify, rate limiting, and GST tax invoice generation', async () => {
  const { api, otp } = setup();
  const req = await otp.requestOtp('+919876500001');
  assert.equal(req.sent, true);
  assert.ok(req.devCode);
  assert.throws(() => otp.verifyOtp('+919876500001', '000000'), /Incorrect OTP/);
  assert.equal(otp.verifyOtp('+919876500001', req.devCode), true);

  const reg = api.registerParent({ phone: '+919876500001', dpdpConsentAccepted: true });
  const ord = await api.createRazorpayOrder(reg.user, { planCode: 'annual_regular' });
  const sig = crypto
    .createHmac('sha256', APP_CONFIG.razorpayKeySecret)
    .update(`${ord.order.razorpayOrderId}|pay_gst_001`)
    .digest('hex');
  api.verifyPayment(reg.user, {
    razorpayOrderId: ord.order.razorpayOrderId,
    razorpayPaymentId: 'pay_gst_001',
    razorpaySignature: sig,
  });

  const inv = api.getOrderInvoice(reg.user, ord.order.id);
  assert.equal(inv.invoice.documentType, 'PAYMENT_RECEIPT');
  assert.equal(inv.invoice.item.netPayableInr, 399);
  assert.equal(inv.invoice.item.totalGstInr, 60.86);
  assert.equal(inv.invoice.item.taxableValueInr, 338.14);
  assert.ok(inv.html.includes('Payment Receipt'));

  // Rate limit gift redemptions after 8 attempts in a minute
  for (let i = 0; i < 8; i++) {
    assert.throws(() => api.redeemGiftCode(reg.user, `BADCODE00${i}`));
  }
  assert.throws(() => api.redeemGiftCode(reg.user, 'BADCODE999'), /Too many requests/);
});

test('web password auth and RBAC enforcement for admin console', () => {
  const { api } = setup();

  // Parent signs up with password (no SMS OTP needed)
  const parentReg = api.registerParent({
    email: 'mom@example.com',
    password: 'StrongPassword1',
    authProvider: 'password',
    dpdpConsentAccepted: true,
  });
  assert.equal(parentReg.user.role, 'parent');
  assert.equal('passwordHash' in parentReg.user, false);

  const parentLogin = api.loginWithPassword('mom@example.com', 'StrongPassword1');
  assert.equal(parentLogin.user.email, 'mom@example.com');
  assert.throws(() => api.loginWithPassword('mom@example.com', 'WrongPass'), /Invalid/);

  // Parent blocked from ALL admin endpoints
  assert.throws(() => api.adminGetOverview(parentLogin.user), /Access denied/);
  assert.throws(() => api.adminListOrders(parentLogin.user), /Access denied/);

  // Seeded Super Admin logs in
  const adminLogin = api.loginWithPassword(APP_CONFIG.adminEmail, APP_CONFIG.adminPassword);
  assert.equal(adminLogin.user.role, 'super_admin');

  // Super Admin assigns content_manager role to another user
  const cmReg = api.registerParent({
    email: 'editor@example.com',
    password: 'EditorPassword1',
    authProvider: 'password',
    dpdpConsentAccepted: true,
  });
  api.adminUpdateUserRole(adminLogin.user, cmReg.user.id, 'content_manager');
  const cmUser = api.loginWithPassword('editor@example.com', 'EditorPassword1').user;

  // content_manager can inspect content packs & overview, NOT pricing or roles
  assert.equal(api.adminGetContentPacks(cmUser).packs.length, 2);
  assert.throws(() => api.adminUpdatePlan(cmUser, 'annual_regular', { amountPaise: 100 }), /Access denied/);
  assert.throws(() => api.adminUpdateUserRole(cmUser, parentReg.user.id, 'super_admin'), /Access denied/);

  // Super Admin generates single-use Gift Code & parent redeems it
  const gift = api.adminGenerateGiftCode(adminLogin.user, { planCode: 'lifetime_regular' });
  const redeemed = api.redeemGiftCode(parentLogin.user, gift.code);
  assert.equal(redeemed.redeemed, true);
  assert.equal(redeemed.access.planCode, 'lifetime_regular');
  assert.ok(api.adminGetOverview(adminLogin.user).recentAuditLogs.length >= 2);
});

test('Google Sign-In verifies aud/email_verified and enforces DPDP consent for new users', async () => {
  const { api } = setup();
  const prevClientId = APP_CONFIG.googleClientId;
  const prevFetch = globalThis.fetch;
  APP_CONFIG.googleClientId = 'test-client-id.apps.googleusercontent.com';

  try {
    globalThis.fetch = async () => ({
      ok: true,
      json: async () => ({
        aud: 'test-client-id.apps.googleusercontent.com',
        email: 'googlemom@example.com',
        email_verified: 'true',
        name: 'Google Mom',
        exp: String(Math.floor(Date.now() / 1000) + 3600),
      }),
    });

    // Reject new user without consent
    await assert.rejects(
      () => api.loginWithGoogle({ idToken: 'valid.jwt.token', dpdpConsentAccepted: false }),
      /DPDP Act 2023/,
    );

    // Succeed with consent
    const created = await api.loginWithGoogle({ idToken: 'valid.jwt.token', dpdpConsentAccepted: true });
    assert.equal(created.user.email, 'googlemom@example.com');
    assert.equal(created.user.authProvider, 'google');

    // Existing user can sign in again without re-passing consent
    const again = await api.loginWithGoogle({ idToken: 'valid.jwt.token' });
    assert.equal(again.user.id, created.user.id);

    // Reject mismatched audience
    globalThis.fetch = async () => ({
      ok: true,
      json: async () => ({
        aud: 'wrong-client-id.apps.googleusercontent.com',
        email: 'attacker@example.com',
        email_verified: 'true',
      }),
    });
    await assert.rejects(
      () => api.loginWithGoogle({ idToken: 'bad.jwt.token', dpdpConsentAccepted: true }),
      /audience mismatch/,
    );
  } finally {
    APP_CONFIG.googleClientId = prevClientId;
    globalThis.fetch = prevFetch;
  }
});

test('Voice Studio loads 174 slots, saves/streams/deletes audio & enforces RBAC', () => {
  const { api } = setup();
  const voice = new VoiceService();

  const initial = voice.listSlotsWithStatus();
  assert.equal(initial.totalSlots, 174);
  assert.equal(initial.priorityTotal, 60);

  const slotId = 'myth_bal_ganesha__5_6__hi';
  const fakeOpusB64 = Buffer.from('OggS_test_audio_payload_1234').toString('base64');

  const saved = voice.saveClip(
    slotId,
    { originalName: 'ganesha_story.opus', mimeType: 'audio/ogg', dataBase64: fakeOpusB64 },
    'admin@balkadam.vibears.in',
  );
  assert.equal(saved.saved, true);
  assert.ok(saved.url.includes('/api/v1/voice/files/'));

  const manifest = voice.getPublicManifest();
  assert.ok(manifest.clips[slotId]);

  // Path traversal & unknown slot protection
  assert.throws(() => voice.resolveAudioFilePath('../secret.txt'), /Invalid/);
  assert.throws(
    () => voice.saveClip('../../evil', { dataBase64: fakeOpusB64 }, 'x'),
    /Unknown voice slot/,
  );

  // RBAC: parent & finance_viewer blocked; super_admin allowed
  const admin = api.loginWithPassword(APP_CONFIG.adminEmail, APP_CONFIG.adminPassword).user;
  const parent = api.registerParent({ email: 'vp@example.com', dpdpConsentAccepted: true }).user;
  assert.throws(() => api.requireVoiceEditor(parent), /Access denied/);
  assert.doesNotThrow(() => api.requireVoiceEditor(admin));

  // Cleanup test clip
  const del = voice.deleteClip(slotId);
  assert.equal(del.deleted, true);
  assert.equal(voice.getPublicManifest().clips[slotId], undefined);
});
