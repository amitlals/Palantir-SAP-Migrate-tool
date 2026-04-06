# Detailed Installation Walkthrough

## Overview

Palantir's SAP connector is a **SAP Certified ABAP Add-On** (Connector 2.0, developed with Diskover Limited) that installs directly into your SAP NetWeaver Application Server via the SAINT transaction. This is not a cloud-side API adapter — it's native ABAP running inside SAP.

## Step-by-Step Installation

### Step 1: Download the Connector Package

1. Go to [Palantir SAP Download](https://www.palantir.com/docs/foundry/sap/download-sap-addon)
2. Download `FOUNDRY-SAPCONN-INST-SP00SPxx.SAR`
3. Upload the SAR file to your SAP server's transport directory

### Step 2: Load Packages in SAINT

1. Run transaction `SAINT`
2. Go to **Installation Package** → **Load Packages** → **From Application Server** (or Front End)
3. Select the SAR file
4. You should see four components appear: PALANTIR, PALCONN, PALAGENT, PALODATA

### Step 3: Install PALANTIR (Foundation)

> **Critical:** This MUST be installed first. All other components depend on it.

1. In SAINT, select only **PALANTIR**
2. Click **Start**
3. Follow the import wizard — accept defaults
4. Wait approximately 10 minutes
5. Verify status: *"The Add-on rel. was installed successfully."*

### Step 4: Install PALCONN (Extraction Engine)

1. In SAINT, select **PALCONN**
2. Click **Start**
3. Follow the import wizard
4. Wait approximately 10 minutes
5. Verify successful installation

### Step 5: (Optional) Install PALAGENT

Install this if you need to connect to legacy SAP systems below NW 7.4 SP05 via RFC.

### Step 6: (Optional) Install PALODATA

Install this if you need OData-based ODP extraction for S/4HANA systems running NW 7.50 SP09+.

### Step 7: Post-Installation Wizard

Run `/n/PALANTIR/POST_INST` and complete all 10 steps:

1. **Directory Correction** — Fix installation directory paths
2. **SICF Service Activation** — Activate `/sap/palantir/*` HTTP services
3. **Role Generation** — Generate the necessary authorization roles
4. **Role Assignment** — Assign generated roles to the Foundry service user
5. **Parameter Configuration** — Set resource check thresholds:
   - CPU Load: 80
   - CPU User: 80
   - Memory Free: 5%
   - Min Background Process: 1
   - Min DIA Process: 1
6. **ICM Verification** — Ensure HTTPS endpoint is correctly configured
7. **SLT Configuration Step 1** — Prepare SLT for change data capture
8. **SLT Configuration Step 2** — Configure SLT tables
9. **SLT Configuration Step 3** — Activate SLT monitoring
10. **SLT Configuration Step 4** — Validate SLT setup

### Step 8: Verify Installation

1. Check SICF services are active:
   ```
   Transaction SICF → /sap/palantir/* → all services should be green
   ```

2. Test resource endpoint from browser:
   ```
   https://<sap-server>:<port>/sap/palantir/system?obj=resource
   ```

3. Open Connector Cockpit:
   ```
   /n/PALANTIR/COCKPIT → Health Check → Execute All
   ```

## Time Estimates

| Component | Install Time | Notes |
|---|---|---|
| PALANTIR | ~10 min | Must be first |
| PALCONN | ~10 min | Core engine |
| PALAGENT | ~10 min | Optional, for legacy NW |
| PALODATA | ~10 min | Optional, for OData ODP |
| Post-Install Wizard | ~30 min | 10 configuration steps |
| **Total** | **~1-2 hours** | Including verification |
