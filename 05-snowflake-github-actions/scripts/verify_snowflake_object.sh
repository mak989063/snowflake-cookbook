#!/usr/bin/env bash

set -euo pipefail

# Usage: verify_snowflake_object.sh <database> <schema> <table>

DATABASE="${1:?Usage: verify_snowflake_object.sh <database> <schema> <table>}"
SCHEMA="${2:?Usage: verify_snowflake_object.sh <database> <schema> <table>}"
TABLE="${3:?Usage: verify_snowflake_object.sh <database> <schema> <table>}"

# Validate identifiers before inserting them into SQL.
for IDENTIFIER in "$DATABASE" "$SCHEMA" "$TABLE"; do
    if [[ ! "$IDENTIFIER" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
        echo "ERROR: Invalid Snowflake identifier: ${IDENTIFIER}"
        exit 1
    fi
done

DATABASE=$(printf '%s' "$DATABASE" | tr '[:lower:]' '[:upper:]')
SCHEMA=$(printf '%s' "$SCHEMA" | tr '[:lower:]' '[:upper:]')
TABLE=$(printf '%s' "$TABLE" | tr '[:lower:]' '[:upper:]')

echo "Starting Snowflake object verification..."
echo "Database: ${DATABASE}"
echo "Schema: ${SCHEMA}"
echo "Table: ${TABLE}"

# Local execution uses a saved connection.
# GitHub Actions uses environment-based temporary authentication.
SNOW_CMD=(snow sql)

if [[ -n "${SNOWFLAKE_CONNECTION_NAME:-}" ]]; then
    SNOW_CMD+=(-c "$SNOWFLAKE_CONNECTION_NAME")
else
    SNOW_CMD+=(--temporary-connection)
fi

RESULT=$("${SNOW_CMD[@]}" \
    --format JSON_EXT \
    -q "
SELECT COUNT(*) AS OBJECT_COUNT
FROM \"${DATABASE}\".INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = '${SCHEMA}'
  AND TABLE_NAME = '${TABLE}'
  AND TABLE_TYPE = 'BASE TABLE';
")

COUNT=$(printf '%s' "$RESULT" | jq -r '.[0].OBJECT_COUNT // empty')

if [[ "$COUNT" == "1" ]]; then
    echo "PASS: Snowflake table exists."
    echo "Verified object: ${DATABASE}.${SCHEMA}.${TABLE}"
else
    echo "FAIL: Expected one table, found: ${COUNT:-invalid result}"
    exit 1
fi
