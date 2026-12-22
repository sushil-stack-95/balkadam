import crypto from 'node:crypto';
import { APP_CONFIG } from './config';

export interface RazorpayOrderCreateResponse {
  id: string;
  amount: number;
  currency: string;
  receipt: string;
  status: string;
  mode: 'live' | 'mock';
}

/**
 * Calls Razorpay's official REST API (`POST https://api.razorpay.com/v1/orders`) when live/real test
 * credentials are configured. Falls back cleanly to a mock order ID in local dev/CI.
 */
export async function createUpstreamRazorpayOrder(params: {
  amountPaise: number;
  currency: 'INR';
  receipt: string;
  notes?: Record<string, string>;
}): Promise<RazorpayOrderCreateResponse> {
  const isConfigured =
    Boolean(APP_CONFIG.razorpayKeyId) &&
    !APP_CONFIG.razorpayKeyId.includes('placeholder') &&
    Boolean(APP_CONFIG.razorpayKeySecret) &&
    !APP_CONFIG.razorpayKeySecret.startsWith('dev_');

  if (!isConfigured) {
    return {
      id: `order_${crypto.randomBytes(8).toString('hex')}`,
      amount: params.amountPaise,
      currency: params.currency,
      receipt: params.receipt,
      status: 'created',
      mode: 'mock',
    };
  }

  const basicAuth = Buffer.from(
    `${APP_CONFIG.razorpayKeyId}:${APP_CONFIG.razorpayKeySecret}`,
  ).toString('base64');

  const res = await fetch('https://api.razorpay.com/v1/orders', {
    method: 'POST',
    headers: {
      Authorization: `Basic ${basicAuth}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      amount: params.amountPaise,
      currency: params.currency,
      receipt: params.receipt,
      payment_capture: 1,
      notes: params.notes ?? {},
    }),
  });

  if (!res.ok) {
    const bodyText = await res.text();
    throw new Error(`Razorpay order API failed (${res.status}): ${bodyText}`);
  }

  const data = (await res.json()) as {
    id: string;
    amount: number;
    currency: string;
    receipt: string;
    status: string;
  };
  return { ...data, mode: 'live' };
}
