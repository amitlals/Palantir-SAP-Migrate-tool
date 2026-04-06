#!/bin/bash
# =============================================================================
# Palantir Foundry SAP Connector - End-to-End Connectivity Validation
# =============================================================================
# Usage: ./validate-connection.sh <sap-host> <port> <username> <password>
#
# Runs a series of checks to validate that your SAP system is ready
# for Palantir Foundry connectivity.
# =============================================================================

SAP_HOST=${1:?"Usage: $0 <sap-host> <port> <username> <password>"}
SAP_PORT=${2:?"Usage: $0 <sap-host> <port> <username> <password>"}
SAP_USER=${3:?"Usage: $0 <sap-host> <port> <username> <password>"}
SAP_PASS=${4:?"Usage: $0 <sap-host> <port> <username> <password>"}

BASE_URL="https://${SAP_HOST}:${SAP_PORT}"
PASS_COUNT=0
FAIL_COUNT=0

echo "=========================================="
echo "Palantir SAP Connector - Connection Validation"
echo "=========================================="
echo "Target: ${SAP_HOST}:${SAP_PORT}"
echo "Date:   $(date)"
echo ""

# --- Check 1: Network Connectivity ---
echo "[1/5] Network Connectivity..."
if nc -z -w 10 "${SAP_HOST}" "${SAP_PORT}" 2>/dev/null; then
    echo "  PASS - Port ${SAP_PORT} is reachable"
    ((PASS_COUNT++))
else
    echo "  FAIL - Cannot reach ${SAP_HOST}:${SAP_PORT}"
    echo "  → Check NSG rules, VM firewall, and SAP ICM status"
    ((FAIL_COUNT++))
fi

# --- Check 2: HTTPS/TLS ---
echo "[2/5] HTTPS/TLS Handshake..."
TLS_RESULT=$(echo | openssl s_client -connect "${SAP_HOST}:${SAP_PORT}" -servername "${SAP_HOST}" 2>/dev/null | head -1)
if echo "${TLS_RESULT}" | grep -q "CONNECTED"; then
    echo "  PASS - TLS handshake successful"
    ((PASS_COUNT++))
else
    echo "  WARN - TLS handshake issue (may still work with HTTP)"
    echo "  → For production, configure HTTPS in SMICM and STRUST"
fi

# --- Check 3: Palantir Resource Endpoint ---
echo "[3/5] Palantir Resource Endpoint..."
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" \
    --connect-timeout 10 -k \
    -u "${SAP_USER}:${SAP_PASS}" \
    "${BASE_URL}/sap/palantir/system?obj=resource" 2>/dev/null)

if [ "$HTTP_CODE" = "200" ]; then
    echo "  PASS - Resource endpoint responding (HTTP 200)"
    ((PASS_COUNT++))
elif [ "$HTTP_CODE" = "401" ] || [ "$HTTP_CODE" = "403" ]; then
    echo "  WARN - Endpoint active but auth issue (HTTP ${HTTP_CODE})"
    echo "  → Check user roles: /PALANTIR/POST_INST steps 3-4"
    ((FAIL_COUNT++))
else
    echo "  FAIL - Resource endpoint not responding (HTTP ${HTTP_CODE})"
    echo "  → Activate SICF services: Transaction SICF → /sap/palantir/*"
    ((FAIL_COUNT++))
fi

# --- Check 4: SAP System Info ---
echo "[4/5] SAP System Info Endpoint..."
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" \
    --connect-timeout 10 -k \
    -u "${SAP_USER}:${SAP_PASS}" \
    "${BASE_URL}/sap/palantir/system?obj=info" 2>/dev/null)

if [ "$HTTP_CODE" = "200" ]; then
    echo "  PASS - System info endpoint responding (HTTP 200)"
    ((PASS_COUNT++))
else
    echo "  WARN - System info endpoint returned HTTP ${HTTP_CODE}"
fi

# --- Check 5: DNS Resolution ---
echo "[5/5] DNS Resolution..."
if host "${SAP_HOST}" > /dev/null 2>&1; then
    RESOLVED_IP=$(host "${SAP_HOST}" | head -1 | awk '{print $NF}')
    echo "  PASS - ${SAP_HOST} resolves to ${RESOLVED_IP}"
    ((PASS_COUNT++))
else
    echo "  INFO - DNS resolution failed for ${SAP_HOST}"
    echo "  → If using IP address directly, this is expected"
    echo "  → For Foundry cloud workers, use public IP (not Azure internal DNS)"
fi

echo ""
echo "=========================================="
echo "Results: ${PASS_COUNT} passed, ${FAIL_COUNT} failed"
echo "=========================================="

if [ "$FAIL_COUNT" -eq 0 ]; then
    echo "Your SAP system appears ready for Palantir Foundry connectivity!"
else
    echo "Please resolve the failed checks before configuring Foundry."
    echo "See docs/TROUBLESHOOTING.md for detailed resolution steps."
fi
