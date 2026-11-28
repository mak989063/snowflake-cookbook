#!/usr/bin/env bash

set -euo pipefail

# Verify that exactly one deployment audit record exists.

RUN_ID="${1:?Usage: verify_deployment.sh <github_run_id>}"
ENVIRONMENT="${2:-DEV}"

echo "Starting deployment verification..."
echo "Pipeline Run ID: ${RUN_ID}"
echo "Environment: ${ENVIRONMENT}"

RESULT=$(snow sql -c devops_ci \
  --format JSON_EXT \
  -q "
SELECT COUNT(*) AS DEPLOYMENT_COUNT
FROM DEVOPS_LAB_DB.RAW.GITHUB_ACTIONS_DEPLOYMENT
WHERE PIPELINE_RUN_ID = '${RUN_ID}'
  AND ENVIRONMENT = '${ENVIRONMENT}';
")

COUNT=$(printf '%s' "$RESULT" | jq -r '.[0].DEPLOYMENT_COUNT // empty')

if [[ "$COUNT" == "1" ]]; then
    echo "PASS: Deployment verification successful."
    exit 0
else
    echo "FAIL: Expected exactly one deployment record. Found: ${COUNT:-invalid result}"
    exit 1
fi
