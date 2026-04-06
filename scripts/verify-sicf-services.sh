#!/bin/bash
# =============================================================================
# Palantir Foundry SAP Connector - SICF Service Verification
# =============================================================================
# Usage: ./verify-sicf-services.sh <sap-host> <port> [username] [password]
#
# This script checks if the Palantir SICF services are accessible
# on your SAP system by hitting the resource endpoint.
# =============================================================================

SAP_HOST=${1:?"Usage: $0 <sap-host> <port> [username] [password]"}
SAP_PORT=${2:?"Usage: $0 <sap-host> <port> [username] [password]"}
SAP_USER=${3:-""}
SAP_PASS=${4:-""}

echo "=========================================="
echo "Palantir SICF Service Verification"
echo "=========================================="
echo "Host: $SAP_HOST"
echo "Port: $SAP_PORT"
echo ""

# Build base URL
BASE_URL="https://${SAP_HOST}:${SAP_PORT}"

# Build auth flag
AUTH_FLAG=""
if [ -n "$SAP_USER" ] && [ -n "$SAP_PASS" ]; then
    AUTH_FLAG="-u ${SAP_USER}:${SAP_PASS}"
fi

# Test endpoints
ENDPOINTS=(
    "/sap/palantir/system?obj=resource"
    "/sap/palantir/system?obj=info"
)

echo "Testing Palantir endpoints..."
echo ""

for endpoint in "${ENDPOINTS[@]}"; do
    URL="${BASE_URL}${endpoint}"
    echo -n "  ${endpoint} ... "

    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" \
        --connect-timeout 10 \
        --max-time 30 \
        -k \
        ${AUTH_FLAG} \
        "${URL}" 2>/dev/null)

    if [ "$HTTP_CODE" = "200" ]; then
        echo "OK (HTTP ${HTTP_CODE})"
    elif [ "$HTTP_CODE" = "401" ]; then
        echo "AUTH REQUIRED (HTTP 401) - Service is active but needs credentials"
    elif [ "$HTTP_CODE" = "403" ]; then
        echo "FORBIDDEN (HTTP 403) - Service active but user lacks authorization"
    elif [ "$HTTP_CODE" = "404" ]; then
        echo "NOT FOUND (HTTP 404) - Service may be inactive in SICF"
    elif [ "$HTTP_CODE" = "000" ]; then
        echo "UNREACHABLE - Cannot connect to ${SAP_HOST}:${SAP_PORT}"
    else
        echo "HTTP ${HTTP_CODE}"
    fi
done

echo ""
echo "=========================================="
echo "If services show 404, activate them in:"
echo "  Transaction SICF → /sap/palantir/*"
echo "  Right-click → Activate Service"
echo "=========================================="
