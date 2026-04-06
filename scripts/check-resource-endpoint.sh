#!/bin/bash
# =============================================================================
# Palantir Foundry SAP Connector - Resource Endpoint Check
# =============================================================================
# Usage: ./check-resource-endpoint.sh <sap-host> <port> <username> <password>
#
# Queries the SAP system's Palantir resource endpoint to check current
# system health metrics (CPU, memory, work processes).
# =============================================================================

SAP_HOST=${1:?"Usage: $0 <sap-host> <port> <username> <password>"}
SAP_PORT=${2:?"Usage: $0 <sap-host> <port> <username> <password>"}
SAP_USER=${3:?"Usage: $0 <sap-host> <port> <username> <password>"}
SAP_PASS=${4:?"Usage: $0 <sap-host> <port> <username> <password>"}

URL="https://${SAP_HOST}:${SAP_PORT}/sap/palantir/system?obj=resource"

echo "=========================================="
echo "Palantir Resource Check"
echo "=========================================="
echo "URL: ${URL}"
echo ""

RESPONSE=$(curl -s \
    --connect-timeout 10 \
    --max-time 30 \
    -k \
    -u "${SAP_USER}:${SAP_PASS}" \
    "${URL}" 2>&1)

HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" \
    --connect-timeout 10 \
    --max-time 30 \
    -k \
    -u "${SAP_USER}:${SAP_PASS}" \
    "${URL}" 2>/dev/null)

if [ "$HTTP_CODE" = "200" ]; then
    echo "Status: Connected (HTTP 200)"
    echo ""
    echo "Response:"
    echo "${RESPONSE}" | python3 -m json.tool 2>/dev/null || echo "${RESPONSE}"
else
    echo "Status: Failed (HTTP ${HTTP_CODE})"
    echo ""
    echo "Troubleshooting:"
    echo "  - Verify SICF services are active: Transaction SICF → /sap/palantir/*"
    echo "  - Check ICM is running: Transaction SMICM → Display Services"
    echo "  - Verify user has Palantir authorization roles assigned"
fi
