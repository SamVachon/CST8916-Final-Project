#!/usr/bin/env bash
# Try only free F1; never fall back to a paid SKU.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
RG=RideauCanalRG
APP=rideau-canal-dashboard-sv
REGION=${1:-westus3}
PLAN="rideau-canal-plan-$REGION"
if ! az appservice plan create -g "$RG" -n "$PLAN" --location "$REGION" --sku F1 --is-linux -o none; then
  echo 'Free plan failed. Document quota error; do not upgrade automatically.'; exit 1
fi
az webapp create -g "$RG" -n "$APP" --plan "$PLAN" --runtime 'NODE:22-lts' -o none
# App settings are private server-side. Exclude PORT so App Service can provide its own.
set -a; source "$ROOT/rideau-canal-dashboard/.env"; set +a
az webapp config appsettings set -g "$RG" -n "$APP" --settings COSMOS_ENDPOINT="$COSMOS_ENDPOINT" COSMOS_KEY="$COSMOS_KEY" COSMOS_DATABASE="$COSMOS_DATABASE" COSMOS_CONTAINER="$COSMOS_CONTAINER" SCM_DO_BUILD_DURING_DEPLOYMENT=true -o none
az webapp config set -g "$RG" -n "$APP" --startup-file 'npm start' -o none
TEMP=$(mktemp -d); trap 'rm -rf "$TEMP"' EXIT
(cd "$ROOT/rideau-canal-dashboard" && zip -qr "$TEMP/dashboard.zip" server.js package.json public docs README.md .gitignore .env.example; if [[ -f package-lock.json ]]; then zip -q "$TEMP/dashboard.zip" package-lock.json; fi)
az webapp deploy -g "$RG" -n "$APP" --src-path "$TEMP/dashboard.zip" --type zip
HOST=$(az webapp show -g "$RG" -n "$APP" --query defaultHostName -o tsv)
echo "Dashboard: https://$HOST"
