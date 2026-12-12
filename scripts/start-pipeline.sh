#!/usr/bin/env bash
set -euo pipefail
SUB=$(az account show --query id -o tsv)
URL="https://management.azure.com/subscriptions/$SUB/resourceGroups/RideauCanalRG/providers/Microsoft.StreamAnalytics/streamingjobs/rideau-canal-analytics"
az rest --method post --url "$URL/start?api-version=2021-10-01-preview" --body '{"outputStartMode":"JobStartTime"}' -o none
for i in {1..60}; do
  STATE=$(az rest --method get --url "$URL?api-version=2021-10-01-preview" --query properties.jobState -o tsv)
  echo "Job state: $STATE"
  case "$STATE" in Running) exit 0;; Failed|Degraded) exit 1;; esac
  sleep 5
done
echo 'Check job state in the portal before proceeding.'; exit 1
