# AWS Server Deployment Guide (Ready When Server Is Provisioned)

Once your AWS account / EC2 instance is ready, we will configure everything below directly on the server and share live URLs & credentials back with you.

## Recommended Lean Starter Stack (Low Monthly Cost)
* **Compute:** AWS EC2 (`t3.small` or `t4g.small` Ubuntu 24.04, `ap-south-1` Mumbai region for low Indian latency)
* **Database:** AWS RDS MySQL 8 (`db.t4g.micro` Single-AZ) — *or local MySQL 8 on EC2 for MVP testing*
* **Media Storage & CDN:** AWS S3 bucket (`private`, `ap-south-1`) + **CloudFront** (Origin Access Control)
* **Reverse Proxy + SSL:** Nginx + Let's Encrypt Certbot (HTTPS mandatory for Razorpay & Play Store!)
* **Process Manager:** PM2 (auto-restarts NestJS backend on crash/reboot)

## What Will Be Created & Configured on Server
1. Clone repo & install Node.js 22 LTS + PM2 + Nginx.
2. Apply MySQL 8 schema & seeds:
   ```bash
   mysql -h <DB_HOST> -u <DB_USER> -p bharat_sanskar < backend/sql/001_schema.sql
   mysql -h <DB_HOST> -u <DB_USER> -p bharat_sanskar < backend/sql/002_seed_defaults.sql
   ```
3. Configure `backend/.env` (never commit `.env` to Git!):
   * `PORT=3000`, `NODE_ENV=production`
   * `DB_HOST`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`
   * Strong 64-char `JWT_SECRET`
   * `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET`
   * `ADMIN_EMAIL`, strong `ADMIN_PASSWORD`
   * Optional (add later): `SUPPLIER_GSTIN` (leave blank before registration → receipts mode), `SMS_PROVIDER`, `SMS_API_KEY`
4. Build & start backend + serve website & admin panel:
   ```bash
   cd backend && npm ci && npm run build
   pm2 start dist/main.js --name balkadam-api
   pm2 save && pm2 startup
   ```
5. Nginx HTTPS routing (`balkadam.vibears.in`):
   * `/` → `web/` (Landing Page, User Portal, RBAC Admin, Privacy Policy, Delete Account)
   * `/api/` → `http://127.0.0.1:3000/api/`
6. Point Razorpay Webhook to: `https://balkadam.vibears.in/api/v1/webhooks/razorpay` (events: `payment.captured`, `refund.processed`).
7. Configure Google Play Console URLs:
   * Privacy Policy: `https://balkadam.vibears.in/privacy-policy.html`
   * Account Deletion: `https://balkadam.vibears.in/delete-account.html`

## Important Note for Personal Google Play Developer Accounts
* New personal accounts require **12 testers opted in for 14 continuous days** in Closed Testing before Production unlock.
* Enroll in **Google Play India Alternative Billing** before shipping in-app Razorpay checkout for digital unlocks on Play Store.
