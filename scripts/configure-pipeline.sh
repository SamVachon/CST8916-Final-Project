#!/usr/bin/env bash
# Configure the existing resources; no new paid resources are created.
set -euo pipefail
umask 077
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
RG=RideauCanalRG
HUB=rideau-canal-iot-sv
COSMOS=rideau-canal-cosmos-sv
STORAGE=rideaucanalstoragesv
ASA=rideau-canal-analytics
SUB=$(az account show --query id -o tsv)
URL="https://management.azure.com/subscriptions/$SUB/resourceGroups/$RG/providers/Microsoft.StreamAnalytics/streamingjobs/$ASA"
API=2021-10-01-preview
TEMP=$(mktemp -d)
trap 'rm -rf "$TEMP"' EXIT
put() { az rest --method put --url "$URL/$1?api-version=$API" --body "@$2" -o none; }
echo 'Checking resource group and Stream Analytics state...'
az resource list -g "$RG" --query '[].{Name:name,Type:type}' -o table
STATE=$(az rest --method get --url "$URL?api-version=$API" --query properties.jobState -o tsv)
case "$STATE" in Running|Starting|Stopping) echo "Job is $STATE; stop it in the portal before configuration."; exit 1;; esac
# Service policy is sufficient for reading telemetry. No secret is printed.
IOT_KEY=$(az iot hub policy show --hub-name "$HUB" --name service -g "$RG" --query primaryKey -o tsv)
COSMOS_KEY=$(az cosmosdb keys list -g "$RG" -n "$COSMOS" --query primaryMasterKey -o tsv)
STORAGE_KEY=$(az storage account keys list -g "$RG" -n "$STORAGE" --query '[0].value' -o tsv)
for value in "$IOT_KEY" "$COSMOS_KEY" "$STORAGE_KEY"; do [[ -n "$value" ]] || { echo 'A required key is missing.'; exit 1; }; done
echo 'Setting compatibility level 1.2 to preserve field names...'
az rest --method patch --url "$URL?api-version=$API" --body '{"properties":{"compatibilityLevel":"1.2"}}' -o none
echo 'Configuring IoT Hub input...'
jq -n --arg hub "$HUB" --arg key "$IOT_KEY" '{properties:{type:"Stream",datasource:{type:"Microsoft.Devices/IotHubs",properties:{iotHubNamespace:$hub,sharedAccessPolicyName:"service",sharedAccessPolicyKey:$key,consumerGroupName:"$Default",endpoint:"messages/events"}},serialization:{type:"Json",properties:{encoding:"UTF8"}}}}' > "$TEMP/input.json"
put inputs/sensor-input "$TEMP/input.json"
echo 'Configuring Cosmos DB output...'
jq -n --arg account "$COSMOS" --arg key "$COSMOS_KEY" '{properties:{datasource:{type:"Microsoft.Storage/DocumentDB",properties:{accountId:$account,accountKey:$key,database:"RideauCanalDB",collectionNamePattern:"SensorAggregations",documentId:"id",partitionKey:"location"}}}}' > "$TEMP/cosmos.json"
put outputs/cosmos-output "$TEMP/cosmos.json"
echo 'Configuring Blob Storage output...'
jq -n --arg account "$STORAGE" --arg key "$STORAGE_KEY" '{properties:{datasource:{type:"Microsoft.Storage/Blob",properties:{storageAccounts:[{accountName:$account,accountKey:$key}],container:"historical-data",pathPattern:"aggregations/{date}/{time}",dateFormat:"yyyy/MM/dd",timeFormat:"HH"}},serialization:{type:"Json",properties:{encoding:"UTF8",format:"LineSeparated"}}}}' > "$TEMP/blob.json"
put outputs/blob-output "$TEMP/blob.json"
echo 'Installing five-minute query...'
# 3 is the REST representation of 1/3 SU V2, the smallest V2 capacity.
jq -n --rawfile query "$ROOT/CST8916-Final-Project/stream-analytics/query.sql" '{properties:{streamingUnits:3,query:$query}}' > "$TEMP/query.json"
put transformations/Transformation "$TEMP/query.json"
echo 'Creating private local .env files (never commit these)...'
SENSOR_ENV="$ROOT/rideau-canal-sensor-simulation/.env"
DASH_ENV="$ROOT/rideau-canal-dashboard/.env"
: > "$SENSOR_ENV"
for pair in 'DOWS_LAKE:dows-lake' 'FIFTH_AVENUE:fifth-avenue' 'NAC:nac'; do
  var=${pair%%:*}; dev=${pair#*:}
  conn=$(az iot hub device-identity connection-string show -n "$HUB" -g "$RG" -d "$dev" --query connectionString -o tsv)
  [[ -n "$conn" ]]
  printf '%s=%s\n' "$var" "$conn" >> "$SENSOR_ENV"
done
# Use a read-only Cosmos key for the web server.
READ_KEY=$(az cosmosdb keys list -g "$RG" -n "$COSMOS" --type read-only-keys --query primaryReadonlyMasterKey -o tsv)
ENDPOINT=$(az cosmosdb show -g "$RG" -n "$COSMOS" --query documentEndpoint -o tsv)
[[ -n "$READ_KEY" && -n "$ENDPOINT" ]]
printf 'COSMOS_ENDPOINT=%s\nCOSMOS_KEY=%s\nCOSMOS_DATABASE=RideauCanalDB\nCOSMOS_CONTAINER=SensorAggregations\nPORT=8080\n' "$ENDPOINT" "$READ_KEY" > "$DASH_ENV"
echo 'Configuration complete. No job started yet. Run start-pipeline.sh when ready.'
