#!/usr/bin/env bash
set -euo pipefail

export NVM_DIR="/root/.nvm"
source "$NVM_DIR/nvm.sh"
nvm use 24.14.0

APP_DIR="/var/www/app.equiconnected.com"
BRANCH="main"

echo "==> Starting EquiConnected production deployment"
cd "$APP_DIR"

echo "==> Checking working tree"
if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "ERROR: Production working tree has local changes. Aborting."
  exit 1
fi

echo "==> Fetching latest source"
git fetch origin "$BRANCH"

TARGET="${1:-origin/$BRANCH}"

if ! git rev-parse --verify "$TARGET^{commit}" >/dev/null 2>&1; then
  echo "ERROR: Invalid deployment target: $TARGET"
  exit 1
fi

echo "==> Deploying commit: $(git rev-parse "$TARGET")"
git reset --hard "$TARGET"

echo "==> Installing frontend dependencies"
cd "$APP_DIR/frontend"
npm config set registry https://registry.npmjs.org/

if grep -Rqs "package-firewall.replit.local" package.json package-lock.json 2>/dev/null; then
  echo "==> Regenerating npm lockfile"
  rm -f package-lock.json
fi

npm install --registry=https://registry.npmjs.org/
npm run build

echo "==> Installing backend dependencies"
cd "$APP_DIR"
source "$APP_DIR/.venv/bin/activate"

python -m pip install \
  "alembic>=1.19.1" \
  "argon2-cffi>=25.1.0" \
  "cryptography>=46.0.0" \
  "fastapi>=0.141.1" \
  "httpx>=0.28.1" \
  "pillow>=12.0.0" \
  "psycopg2-binary>=2.9.12" \
  "pydantic-settings>=2.15.0" \
  "pydantic[email]>=2.13.4" \
  "python-jose[cryptography]>=3.5.0" \
  "python-multipart>=0.0.32" \
  "sqlalchemy>=2.0.52" \
  "structlog>=26.1.0" \
  "uvicorn[standard]>=0.52.3"

echo "==> Running database migrations"
cd "$APP_DIR/backend"
alembic upgrade head

echo "==> Reloading EquiConnected production only"
cd "$APP_DIR"
pm2 reload ecosystem.config.cjs --only equiconnected-prod --update-env

echo "==> Checking Nginx configuration"
nginx -t
systemctl reload nginx

echo "==> Checking backend health"
for attempt in $(seq 1 15); do
  if curl --fail --silent http://127.0.0.1:3006/health; then
    echo
    echo "==> Production deployment completed successfully"
    exit 0
  fi
  sleep 2
done

echo "ERROR: Production backend health check failed"
exit 1
