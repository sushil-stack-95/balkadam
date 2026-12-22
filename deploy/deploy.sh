#!/usr/bin/env bash
set -euo pipefail

# One-shot Ubuntu 24.04 deployment helper for BalKadam (balkadam.vibears.in)
# Run on the target server after cloning https://github.com/sushil-stack-95/balkadam.git
# and creating backend/.env with your secrets.

DOMAIN="${DOMAIN:-balkadam.vibears.in}"
APP_DIR="${APP_DIR:-$(pwd)}"
BACKEND_DIR="$APP_DIR/backend"
WEB_DIR="$APP_DIR/web"

if [ ! -f "$BACKEND_DIR/.env" ]; then
  echo "ERROR: $BACKEND_DIR/.env not found. Copy .env.example to .env and fill secrets first."
  exit 1
fi

echo "==> Installing system dependencies (Node 22, Nginx, PM2, Certbot)..."
sudo apt-get update -y
sudo apt-get install -y curl nginx certbot python3-certbot-nginx
if ! command -v node >/dev/null 2>&1; then
  curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
  sudo apt-get install -y nodejs
fi
sudo npm install -g pm2

echo "==> Building content manifest & backend..."
node "$APP_DIR/content/scripts/validate_and_build_manifest.mjs"
cd "$BACKEND_DIR"
npm ci
npm run build

echo "==> Starting backend with PM2..."
pm2 delete balkadam-api >/dev/null 2>&1 || true
pm2 start dist/main.js --name balkadam-api
pm2 save

echo "==> Configuring Nginx for $DOMAIN..."
sudo tee "/etc/nginx/sites-available/$DOMAIN" >/dev/null <<EOF
server {
    listen 80;
    server_name $DOMAIN;

    root $WEB_DIR;
    index index.html;

    location /api/ {
        proxy_pass http://127.0.0.1:3000/api/;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }

    location / {
        try_files \$uri \$uri/ /index.html;
    }
}
EOF

sudo ln -sf "/etc/nginx/sites-available/$DOMAIN" "/etc/nginx/sites-enabled/$DOMAIN"
sudo nginx -t
sudo systemctl reload nginx

echo "==> Done! Enable HTTPS with:"
echo "    sudo certbot --nginx -d $DOMAIN"
echo "==> Razorpay Webhook URL: https://$DOMAIN/api/v1/webhooks/razorpay"
