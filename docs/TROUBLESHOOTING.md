# Extended Troubleshooting Guide

## Installation Issues

### SAINT Dependency Resolution Error

**Symptom:** Import queue aborts when installing PALCONN before PALANTIR.

**Fix:** Always install components in order: PALANTIR → PALCONN → PALAGENT → PALODATA.

### Post-Installation Wizard Fails at Step 2 (SICF)

**Symptom:** SICF service activation fails or services remain inactive.

**Fix:**
1. Manually navigate to `SICF`
2. Find `/sap/palantir/` in the service tree
3. Right-click each service → Activate
4. If activation fails, check that the service user has `SAP_ALL` or the generated Palantir roles assigned

## Connectivity Issues

### Egress Policy — "Failed to save"

**Symptom:** Cannot create or save network egress policy in Foundry.

**Root Cause:** Sandbox/Developer Tier enrollments often restrict self-service egress.

**Fix:**
1. Contact Palantir support to enable egress at the enrollment level
2. After creation, **explicitly assign** the policy to your source connection (Source → Network Connectivity)
3. This is a two-step process: create policy + assign policy

### DNS Resolution Failure (SapIoException)

**Symptom:** Stack trace shows hostname resolution failure for Azure VM DNS name.

**Root Cause:** Foundry cloud workers run outside your Azure VNet.

**Fix (Dev):** Use the SAP system's public IP address instead of DNS hostname.

**Fix (Prod):** Deploy Data Connection Agent inside Azure VNet — resolves internal DNS natively.

### Connection Timeout

**Symptom:** Foundry times out trying to reach SAP system.

**Checklist:**
- [ ] NSG allows outbound HTTPS (443 or 50000) from agent VM
- [ ] SAP ICM is running (`SMICM` → Display Services → HTTP/HTTPS active)
- [ ] Azure VM firewall allows inbound on SAP port
- [ ] Egress policy is created AND assigned to source

### SSL/TLS Handshake Failure

**Symptom:** HTTPS connection rejected by SAP system.

**Fix:**
1. Verify certificates in `STRUST` (SSL Server Standard)
2. Check ICM parameters in `RZ10`:
   ```
   icm/server_port_1 = PROT=HTTPS,PORT=44300,TIMEOUT=7200
   ```
3. Restart ICM after changes: `SMICM` → Administration → ICM → Hard Shutdown → Start

## Data Extraction Issues

### Table Not Found

**Symptom:** "TABLE_NAME is not an active table in SAP repository"

**Fix:**
1. Verify table exists: `SE16` → enter table name → Execute
2. Check naming convention:
   - EPM Demo: `SNWD_*` (SNWD_SO_I, SNWD_SO, SNWD_BPA)
   - Standard SAP: `VBAK`, `MARA`, `EKKO`
   - Custom: `Z*` or `Y*`
3. Table must be active — check activation status in `SE11`

### Empty Extraction (0 Rows)

**Symptom:** Sync succeeds but returns no data.

**Checklist:**
- [ ] Table has data in client (`SE16` → show row count)
- [ ] Service user has authorization for the table's authorization group
- [ ] Pre-filters are not over-restricting the extraction
- [ ] Client filter matches (`MANDT` value)

### Slow Extraction Performance

**Checklist:**
- [ ] Check resource thresholds — connector may be backing off due to high system load
- [ ] Verify background work processes available (`SM66`)
- [ ] Check SAP system memory (`ST02`)
- [ ] Consider using pre-filters to reduce data volume
- [ ] For large tables, use incremental sync (Append/Update) instead of Snapshot

## Cockpit Health Check Failures

### Authorization Check Failed

**Fix:** Assign all generated Palantir roles to the service user via `SU01` or `PFCG`.

### ICM Check Failed

**Fix:** Verify HTTPS is enabled and certificates are valid:
```
SMICM → Goto → Services → HTTPS must show "Active"
STRUST → SSL Server Standard → verify certificate chain
```

### SLT Check Failed

**Fix:** SLT configuration is only needed for CDC (Append/Update syncs). If using Snapshot only, this can be ignored. For CDC:
1. Configure SLT via `/n/PALANTIR/POST_INST` steps 7-10
2. Verify SLT server connection in `LTRC`

### Resource Check Failed

**Fix:** SAP system is under stress. Either:
1. Wait for load to decrease
2. Adjust thresholds in `/PALANTIR/PARAM` (not recommended for production)
3. Schedule extractions during off-peak hours
