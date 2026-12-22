import { HttpException, HttpStatus } from '@nestjs/common';

interface WindowBucket {
  count: number;
  resetAtMs: number;
}

/** Simple sliding-window in-memory rate limiter (swap for Redis when scaling multi-instance). */
export class RateLimiter {
  private readonly buckets = new Map<string, WindowBucket>();

  check(key: string, maxRequests: number, windowMs: number): void {
    const now = Date.now();
    const current = this.buckets.get(key);
    if (!current || current.resetAtMs <= now) {
      this.buckets.set(key, { count: 1, resetAtMs: now + windowMs });
      return;
    }
    if (current.count >= maxRequests) {
      const retryAfterSec = Math.ceil((current.resetAtMs - now) / 1000);
      throw new HttpException(
        `Too many requests. Please try again in ${retryAfterSec}s.`,
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }
    current.count += 1;
  }

  resetAll(): void {
    this.buckets.clear();
  }
}
