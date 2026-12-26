import {
  Body,
  Controller,
  Delete,
  Get,
  Header,
  Headers,
  Inject,
  Param,
  Patch,
  Post,
  Req,
  Res,
} from '@nestjs/common';
import fs from 'node:fs';
import { ApiService } from './api.service';
import { OtpService } from './otp.service';
import { VoiceService } from './voice.service';
import type { AgeZone, BillingChannel, Lang, UserRole } from './types';

interface RawBodyRequest {
  rawBody?: Buffer;
  body?: unknown;
}

@Controller('api/v1')
export class ApiController {
  constructor(
    @Inject(ApiService) private readonly api: ApiService,
    @Inject(OtpService) private readonly otp: OtpService,
    @Inject(VoiceService) private readonly voice: VoiceService,
  ) {}

  @Get('health')
  health() {
    return { status: 'ok', service: 'balkadam-api', version: '1.0.0' };
  }

  @Get('catalog/manifest')
  getCatalogManifest() {
    return this.api.getCatalogManifest();
  }

  @Get('pricing/plans')
  getPricing(@Headers('authorization') auth?: string) {
    const user = auth ? this.api.authenticateBearer(auth) : undefined;
    return this.api.getPricingPlans(user);
  }

  @Post('auth/otp/request')
  requestOtp(@Body() body: { target: string }) {
    this.api.rateLimiter.check(`otp_req:${(body.target ?? '').trim().toLowerCase()}`, 5, 60_000);
    return this.otp.requestOtp(body.target ?? '');
  }

  @Post('auth/otp/verify')
  verifyOtp(
    @Body()
    body: {
      target: string;
      code: string;
      dpdpConsentAccepted: boolean;
      dpdpConsentVersion?: string;
    },
  ) {
    this.api.rateLimiter.check(`otp_ver:${(body.target ?? '').trim().toLowerCase()}`, 10, 60_000);
    this.otp.verifyOtp(body.target ?? '', body.code ?? '');
    const isEmail = (body.target ?? '').includes('@');
    return this.api.registerParent({
      phone: isEmail ? undefined : body.target,
      email: isEmail ? body.target : undefined,
      authProvider: isEmail ? 'email_otp' : 'phone_otp',
      dpdpConsentAccepted: body.dpdpConsentAccepted,
      dpdpConsentVersion: body.dpdpConsentVersion,
    });
  }

  @Get('auth/config')
  authConfig() {
    return this.api.getPublicAuthConfig();
  }

  @Post('auth/google')
  googleLogin(
    @Body()
    body: {
      idToken: string;
      dpdpConsentAccepted?: boolean;
      dpdpConsentVersion?: string;
    },
  ) {
    this.api.rateLimiter.check('google_login', 30, 60_000);
    return this.api.loginWithGoogle(body);
  }

  @Post('auth/web/register')
  webRegister(
    @Body()
    body: {
      email?: string;
      phone?: string;
      displayName?: string;
      password: string;
      dpdpConsentAccepted: boolean;
    },
  ) {
    return this.api.registerParent({
      ...body,
      authProvider: 'password',
    });
  }

  @Post('auth/web/login')
  webLogin(@Body() body: { identifier: string; password: string }) {
    return this.api.loginWithPassword(body.identifier, body.password);
  }

  @Get('me')
  getMe(@Headers('authorization') auth?: string) {
    const user = this.api.authenticateBearer(auth);
    return this.api.getMe(user);
  }

  @Post('auth/register')
  register(
    @Body()
    body: {
      phone?: string;
      email?: string;
      displayName?: string;
      authProvider?: 'phone_otp' | 'google' | 'email_otp';
      dpdpConsentAccepted: boolean;
      dpdpConsentVersion?: string;
    },
  ) {
    return this.api.registerParent(body);
  }

  @Get('profiles')
  listProfiles(@Headers('authorization') auth?: string) {
    const user = this.api.authenticateBearer(auth);
    return { profiles: this.api.listChildProfiles(user) };
  }

  @Post('profiles')
  createProfile(
    @Headers('authorization') auth: string | undefined,
    @Body()
    body: {
      nickname: string;
      avatarKey?: string;
      ageZone: AgeZone;
      manualZoneOverride?: boolean;
      preferredLang?: Lang;
    },
  ) {
    const user = this.api.authenticateBearer(auth);
    return this.api.createChildProfile(user, body);
  }

  @Get('entitlements/me')
  getEntitlement(@Headers('authorization') auth?: string) {
    const user = this.api.authenticateBearer(auth);
    return this.api.getEntitlementStatus(user);
  }

  @Get('orders/me')
  listOrders(@Headers('authorization') auth?: string) {
    const user = this.api.authenticateBearer(auth);
    return { orders: this.api.listUserOrders(user) };
  }

  @Get('orders/:id/invoice')
  getInvoice(
    @Headers('authorization') auth: string | undefined,
    @Param('id') orderId: string,
  ) {
    const user = this.api.authenticateBearer(auth);
    return this.api.getOrderInvoice(user, orderId);
  }

  @Get('orders/:id/invoice.html')
  @Header('Content-Type', 'text/html; charset=utf-8')
  getInvoiceHtml(
    @Headers('authorization') auth: string | undefined,
    @Param('id') orderId: string,
  ) {
    const user = this.api.authenticateBearer(auth);
    return this.api.getOrderInvoice(user, orderId).html;
  }

  @Post('orders/razorpay')
  createOrder(
    @Headers('authorization') auth: string | undefined,
    @Body()
    body: {
      planCode: string;
      billingChannel?: BillingChannel;
      autoPayRequested?: boolean;
    },
  ) {
    const user = this.api.authenticateBearer(auth);
    return this.api.createRazorpayOrder(user, body);
  }

  @Post('payments/razorpay/verify')
  verifyPayment(
    @Headers('authorization') auth: string | undefined,
    @Body()
    body: {
      razorpayOrderId: string;
      razorpayPaymentId: string;
      razorpaySignature: string;
      method?: string;
      upiFlow?: string;
    },
  ) {
    const user = this.api.authenticateBearer(auth);
    return this.api.verifyPayment(user, body);
  }

  @Post('webhooks/razorpay')
  webhook(
    @Req() req: RawBodyRequest,
    @Headers('x-razorpay-signature') signature?: string,
  ) {
    const rawBody = req.rawBody
      ? req.rawBody.toString('utf8')
      : JSON.stringify(req.body ?? {});
    return this.api.handleRazorpayWebhook(rawBody, signature);
  }

  @Post('gifts/redeem')
  redeemGift(
    @Headers('authorization') auth: string | undefined,
    @Body() body: { code: string },
  ) {
    const user = this.api.authenticateBearer(auth);
    return this.api.redeemGiftCode(user, body.code);
  }

  @Post('waitlist/gift-box')
  giftBoxWaitlist(@Body() body: { contact: string; city?: string }) {
    return this.api.joinGiftBoxWaitlist(body.contact ?? '', body.city);
  }

  @Delete('account')
  deleteAccount(@Headers('authorization') auth?: string) {
    const user = this.api.authenticateBearer(auth);
    return this.api.deleteAccount(user);
  }

  // -------------------- RBAC ADMIN ROUTES --------------------
  @Get('admin/overview')
  adminOverview(@Headers('authorization') auth?: string) {
    return this.api.adminGetOverview(this.api.authenticateBearer(auth));
  }

  @Get('admin/users')
  adminUsers(@Headers('authorization') auth?: string) {
    return this.api.adminListUsers(this.api.authenticateBearer(auth));
  }

  @Patch('admin/users/:id/role')
  adminUpdateRole(
    @Headers('authorization') auth: string | undefined,
    @Param('id') userId: string,
    @Body() body: { role: UserRole },
  ) {
    return this.api.adminUpdateUserRole(this.api.authenticateBearer(auth), userId, body.role);
  }

  @Get('admin/orders')
  adminOrders(@Headers('authorization') auth?: string) {
    return this.api.adminListOrders(this.api.authenticateBearer(auth));
  }

  @Get('admin/plans')
  adminPlans(@Headers('authorization') auth?: string) {
    return this.api.adminListPlans(this.api.authenticateBearer(auth));
  }

  @Patch('admin/plans/:code')
  adminUpdatePlan(
    @Headers('authorization') auth: string | undefined,
    @Param('code') code: string,
    @Body() body: { amountPaise?: number; isActive?: boolean },
  ) {
    return this.api.adminUpdatePlan(this.api.authenticateBearer(auth), code, body);
  }

  @Get('admin/gifts')
  adminGifts(@Headers('authorization') auth?: string) {
    return this.api.adminListGifts(this.api.authenticateBearer(auth));
  }

  @Post('admin/gifts/generate')
  adminGenerateGift(
    @Headers('authorization') auth: string | undefined,
    @Body() body: { planCode: string; greetingMessage?: string; senderOrderRef?: string },
  ) {
    return this.api.adminGenerateGiftCode(this.api.authenticateBearer(auth), body);
  }

  @Get('admin/content/packs')
  adminContentPacks(@Headers('authorization') auth?: string) {
    return this.api.adminGetContentPacks(this.api.authenticateBearer(auth));
  }

  // -------------------- VOICE STUDIO (ADMIN UPLOAD + PUBLIC STREAM) --------------------
  @Get('voice/manifest')
  publicVoiceManifest() {
    return this.voice.getPublicManifest();
  }

  @Get('voice/files/:file')
  streamVoiceFile(@Param('file') file: string, @Res() res: any) {
    const resolved = this.voice.resolveAudioFilePath(file);
    res.setHeader('Content-Type', resolved.mimeType);
    res.setHeader('Cache-Control', 'public, max-age=86400');
    fs.createReadStream(resolved.filePath).pipe(res);
  }

  @Get('admin/voice/slots')
  adminVoiceSlots(@Headers('authorization') auth?: string) {
    const actor = this.api.authenticateBearer(auth);
    this.api.requireVoiceEditor(actor);
    return this.voice.listSlotsWithStatus();
  }

  @Post('admin/voice/slots/:slotId/upload')
  adminUploadVoice(
    @Headers('authorization') auth: string | undefined,
    @Param('slotId') slotId: string,
    @Body() body: { originalName?: string; mimeType?: string; dataBase64: string },
  ) {
    const actor = this.api.authenticateBearer(auth);
    this.api.requireVoiceEditor(actor);
    const saved = this.voice.saveClip(slotId, body, actor.email ?? actor.id);
    this.api.recordVoiceAudit(actor, 'upload_voice_clip', slotId, saved.sizeBytes);
    return saved;
  }

  @Delete('admin/voice/slots/:slotId')
  adminDeleteVoice(
    @Headers('authorization') auth: string | undefined,
    @Param('slotId') slotId: string,
  ) {
    const actor = this.api.authenticateBearer(auth);
    this.api.requireVoiceEditor(actor);
    const result = this.voice.deleteClip(slotId);
    this.api.recordVoiceAudit(actor, 'delete_voice_clip', slotId);
    return result;
  }
}
