#!/usr/bin/env bash

set -euo pipefail

# Usage: verify_deployment.sh <github_run_id> [environment]

RUN_ID="${1:?Usage: verify_deployment.sh <github_run_id> [environment]}"
ENVIRONMENT="${2:-DEV}"

# Validate inputs before using them in SQL.
if [[ ! "$RUN_ID" =~ ^[A-Za-z0-9_-]+$ ]]; then
    echo "ERROR: Invalid pipeline run ID."
    exit 1
fi

if [[ ! "$ENVIRONMENT" =~ ^(DEV|QA|PROD)$ ]]; then
    echo "ERROR: Invalid deployment environment: ${ENVIRONMENT}"
    exit 1
fi

echo "Starting Snowflake deployment verification..."
echo "Pipeline Run ID: ${RUN_ID}"
echo "Environment: ${ENVIRONMENT}"

# Use a named connection locally, or environment-based authentication in CI.
SNOW_CMD=(snow sql)

if [[ -n "${SNOWFLAKE_CONNECTION_NAME:-}" ]]; then
    # Local execution: use the saved connection.
    SNOW_CMD+=(-c "$SNOWFLAKE_CONNECTION_NAME")
else
    # CI execution: use environment-based temporary connection.
    SNOW_CMD+=(--temporary-connection)
fi

RESULT=$("${SNOW_CMD[@]}" \
    --format JSON_EXT \
    -q "
SELECT COUNT(*) AS DEPLOYMENT_COUNT
FROM DEVOPS_LAB_DB.RAW.GITHUB_ACTIONS_DEPLOYMENT
WHERE PIPELINE_RUN_ID = '${RUN_ID}'
  AND ENVIRONMENT = '${ENVIRONMENT}';
")

COUNT=$(printf '%s' "$RESULT" | jq -r '.[0].DEPLOYMENT_COUNT // empty')

if [[ "$COUNT" == "1" ]]; then
    echo "PASS: Exactly one deployment audit record found."
    echo "Deployment verification successful for run ${RUN_ID}."
else
    echo "FAIL: Expected exactly one deployment record."
    echo "Actual record count: ${COUNT:-invalid result}"
    exit 1
fi