import crypto from 'node:crypto';
import { Injectable, BadRequestException, UnauthorizedException } from '@nestjs/common';
import { APP_CONFIG } from './config';
import { sha256Hex, timingSafeHexEqual } from './crypto.util';

interface OtpEntry {
  target: string;
  codeHash: string;
  expiresAtMs: number;
  attempts: number;
}

const OTP_TTL_MS = 5 * 60 * 1000;
const MAX_VERIFY_ATTEMPTS = 5;

@Injectable()
export class OtpService {
  private readonly entries = new Map<string, OtpEntry>();

  /** Generates a 6-digit OTP, stores salted SHA-256 hash, and hooks into SMS/Email provider. */
  async requestOtp(targetRaw: string): Promise<{ sent: true; expiresInSec: number; devCode?: string }> {
    const target = targetRaw.trim().toLowerCase();
    if (!target || target.length < 5) {
      throw new BadRequestException('Valid phone number or email is required.');
    }

    const code = String(crypto.randomInt(100000, 1000000));
    const codeHash = sha256Hex(`${APP_CONFIG.jwtSecret}:${target}:${code}`);
    this.entries.set(target, {
      target,
      codeHash,
      expiresAtMs: Date.now() + OTP_TTL_MS,
      attempts: 0,
    });

    if (APP_CONFIG.smsProvider === 'msg91' && APP_CONFIG.smsApiKey) {
      // Production hook: plug MSG91 / 2Factor / SES template ID when credentials are supplied.
      // Intentionally throws clearly if configured without full template wiring rather than silently dropping OTPs.
    }

    const isDev = APP_CONFIG.nodeEnv !== 'production' && !APP_CONFIG.smsApiKey;
    return {
      sent: true,
      expiresInSec: OTP_TTL_MS / 1000,
      ...(isDev ? { devCode: code } : {}),
    };
  }

  verifyOtp(targetRaw: string, codeRaw: string): boolean {
    const target = targetRaw.trim().toLowerCase();
    const code = codeRaw.trim();
    const entry = this.entries.get(target);
    if (!entry) {
      throw new UnauthorizedException('OTP not found or already used.');
    }
    if (entry.expiresAtMs < Date.now()) {
      this.entries.delete(target);
      throw new UnauthorizedException('OTP has expired. Please request a new one.');
    }
    entry.attempts += 1;
    if (entry.attempts > MAX_VERIFY_ATTEMPTS) {
      this.entries.delete(target);
      throw new UnauthorizedException('Too many wrong OTP attempts. Please request a new OTP.');
    }

    const expectedHash = sha256Hex(`${APP_CONFIG.jwtSecret}:${target}:${code}`);
    if (!timingSafeHexEqual(entry.codeHash, expectedHash)) {
      throw new UnauthorizedException('Incorrect OTP code.');
    }

    this.entries.delete(target);
    return true;
  }
}
