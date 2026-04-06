<p align="center">
  <img src="images/hero-banner.png" alt="Palantir SAP Foundry Connector on Azure" width="800"/>
</p>

<h1 align="center">Palantir SAP Migration Tool on Azure</h1>

<p align="center">
  <strong>A complete hands-on guide to installing, configuring, and running Palantir Foundry's SAP Connector on Azure infrastructure</strong>
</p>

<p align="center">
  <a href="#quick-start">Quick Start</a> &bull;
  <a href="#architecture">Architecture</a> &bull;
  <a href="#installation">Installation</a> &bull;
  <a href="#configuration">Configuration</a> &bull;
  <a href="#troubleshooting">Troubleshooting</a> &bull;
  <a href="#comparison">ADF vs Foundry</a> &bull;
  <a href="#customer-stories">Customer Stories</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/SAP-NetWeaver%207.4%20SP05+-orange?logo=sap" alt="SAP NW 7.4+"/>
  <img src="https://img.shields.io/badge/Azure-IaaS%20%7C%20Gov%20%7C%20Secret-blue?logo=microsoftazure" alt="Azure"/>
  <img src="https://img.shields.io/badge/Palantir-Foundry%20Connector%202.0-black" alt="Palantir Foundry"/>
  <img src="https://img.shields.io/badge/ABAP-Certified%20Add--On-yellow" alt="ABAP Certified"/>
  <img src="https://img.shields.io/badge/License-MIT-green" alt="License"/>
</p>

---

## From the AI Kitchen

> *Two customer conversations, one Saturday afternoon, four ABAP add-ons, 21 custom transaction codes, and a connector cockpit that's cleaner than most of SAP's own monitoring tools.*

This repo documents my hands-on exploration of **Palantir Foundry's SAP Connector** running on **Microsoft Azure**. After hearing multiple enterprise customers mention Palantir Foundry in the context of SAP data migration and digital twin strategies, I installed the connector in my personal SAP sandbox on Azure to understand the technical reality behind the partnership announced at **SAPPHIRE 2025**.

The journey: from ABAP add-on installation through egress policy troubleshooting to live data flowing from SAP S/4HANA into Palantir Foundry — a complete walkthrough of what it actually takes to connect these two platforms.

**Result:** 6,500+ sales order records extracted in **46 seconds**, with automatic metadata discovery across SAP modules, workflow-based table browsing, and a production-ready architecture pattern.

> **Disclaimer:** I work at Microsoft. I build SAP-on-Azure solutions for enterprise customers. This isn't a product endorsement — it's a weekend experiment. Think of this as a field report from someone who took the toy apart to see what's inside. [Full disclaimer →](docs/DISCLAIMER.md)

---

## Table of Contents

- [Quick Start](#quick-start)
- [Architecture Overview](#architecture)
- [Prerequisites](#prerequisites)
- [Installation Guide](#installation)
  - [Phase 1: ABAP Add-On Installation](#phase-1-abap-add-on-installation)
  - [Phase 2: Post-Installation Wizard](#phase-2-post-installation-wizard)
  - [Phase 3: Cloud-Side Connectivity](#phase-3-cloud-side-connectivity)
- [The 21 Transaction Codes](#the-21-transaction-codes)
- [The Connector Cockpit](#the-connector-cockpit)
- [HyperAuto — Software-Defined Data Integration](#hyperauto)
- [Troubleshooting Guide](#troubleshooting)
- [Azure Data Factory vs Palantir Foundry](#comparison)
- [Customer Stories](#customer-stories)
- [Best Practices](#best-practices)
- [Resources & References](#resources--references)
- [Contributing](#contributing)

---

<a name="quick-start"></a>
## Quick Start

```
1. Download SAP Connector    →  palantir.com/docs/foundry/sap/download-sap-addon
2. Install PALANTIR first    →  SAINT → Import → PALANTIR (foundation layer)
3. Install PALCONN           →  SAINT → Import → PALCONN (extraction engine)
4. Run Post-Install Wizard   →  /n/PALANTIR/POST_INST (10 steps)
5. Configure Foundry Source  →  Data Connection → SAP ERP → HTTPS + Basic Auth
6. Create Egress Policy      →  Network Connectivity → Assign to source
7. Sync a table              →  Explore Source → Select table → Snapshot sync
```

> **Time estimate:** ~2-3 hours for first-time setup including troubleshooting. Each ABAP component installs in under 10 minutes.

---

<a name="architecture"></a>
## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────┐
│                        AZURE INFRASTRUCTURE                         │
│                                                                     │
│  ┌───────────────────────┐         ┌──────────────────────────────┐ │
│  │   SAP S/4HANA on VM   │         │  Palantir Foundry on Azure   │ │
│  │                       │  HTTPS  │                              │ │
│  │  ┌─────────────────┐  │◄───────►│  ┌────────────────────────┐ │ │
│  │  │ PALANTIR (Found) │  │   ICM   │  │  Data Connection       │ │ │
│  │  │ PALCONN (Engine) │  │         │  │  Source                │ │ │
│  │  │ PALAGENT (Legacy)│  │         │  └────────┬───────────────┘ │ │
│  │  │ PALODATA (OData) │  │         │           │                 │ │
│  │  └─────────────────┘  │         │  ┌────────▼───────────────┐ │ │
│  │                       │         │  │  HyperAuto V2          │ │ │
│  │  ┌─────────────────┐  │         │  │  (Pipeline Generator)  │ │ │
│  │  │ /PALANTIR/COCKPIT│  │         │  └────────┬───────────────┘ │ │
│  │  │ 21 T-Codes       │  │         │           │                 │ │
│  │  │ Health Monitoring│  │         │  ┌────────▼───────────────┐ │ │
│  │  └─────────────────┘  │         │  │  Ontology Layer        │ │ │
│  │                       │         │  │  (Business Objects)    │ │ │
│  └───────────────────────┘         │  └────────────────────────┘ │ │
│                                     │                              │ │
│  ┌───────────────────────┐         │  Rubix (Hardened K8s)       │ │
│  │ Data Connection Agent │         │  Azure Blob (FIPS 140-2)   │ │
│  │ (Linux VM in VNet)    │─────────│  Ephemeral 48hr compute    │ │
│  │ Outbound-only HTTPS   │         │  Entra ID via SAML 2.0     │ │
│  └───────────────────────┘         └──────────────────────────────┘ │
│                                                                     │
│  Azure Private Link supported │ MACC credit eligible               │
└─────────────────────────────────────────────────────────────────────┘
```

**Key architectural points:**

- Foundry runs on **Palantir Rubix** — a hardened Kubernetes substrate on Azure VMs
- Storage: **Azure Blob Storage** with FIPS 140-2 encryption
- Compute: **Ephemeral 48-hour nodes** (no persistent data on compute)
- Authentication: **Microsoft Entra ID** via SAML 2.0
- Networking: **Outbound-only HTTPS** from Data Connection Agent in your VNet
- **Azure Private Link** fully supported for private connectivity
- Available on **Azure Marketplace** with MACC credit eligibility

**Compliance certifications:**
| Certification | Date | Environment |
|---|---|---|
| FedRAMP High | Dec 2024 | Commercial |
| DoD IL4/IL5 | Apr 2023 | Azure Government |
| DoD IL6 | Available | Azure Gov Secret |
| First partner: Azure OpenAI in classified | Aug 2024 | Classified |

---

<a name="prerequisites"></a>
## Prerequisites

| Requirement | Details |
|---|---|
| **SAP System** | NetWeaver 7.4 SP05+ (PALANTIR + PALCONN), NW 7.50 SP09+ for PALODATA |
| **SAP User** | Admin user with SAINT access for installation; service user for Foundry |
| **Azure** | SAP system on Azure VM (or on-prem with network connectivity) |
| **Palantir Foundry** | Active enrollment (Developer, Standard, or Enterprise) |
| **Network** | HTTPS (port 443 or 50000) from Foundry workers to SAP ICM endpoint |
| **Connector Package** | Download from [Palantir SAP Download](https://www.palantir.com/docs/foundry/sap/download-sap-addon) |

---

<a name="installation"></a>
## Installation Guide

### Phase 1: ABAP Add-On Installation

The connector ships as `FOUNDRY-SAPCONN-INST-SP00SPxx.SAR` containing four ABAP components:

| Component | Required? | Purpose | Min NW Version |
|---|---|---|---|
| **PALANTIR** | **Yes — install first!** | Foundation layer. Shared ABAP objects, data elements, domain definitions | 7.4 SP05 |
| **PALCONN** | Yes | Core extraction engine. SICF endpoints, paging logic, health monitoring | 7.4 SP05 |
| **PALAGENT** | Optional | Remote agent for legacy systems below NW 7.4 SP05 via RFC | Any |
| **PALODATA** | Optional | OData-based ODP extraction for S/4HANA on NW 7.50 SP09+ | 7.50 SP09 |

> **Critical: PALANTIR goes first. Always.** It's the foundation layer — everything else depends on it. Attempting to install PALCONN before PALANTIR triggers a dependency resolution error and aborts the import queue. I learned this the hard way.

**Installation sequence:**

```
Step 1:  SAINT → Load packages → Upload FOUNDRY-SAPCONN-INST-SP00SPxx.SAR
Step 2:  Select PALANTIR only → Start import → Wait (~10 min)
Step 3:  Select PALCONN → Start import → Wait (~10 min)
Step 4:  (Optional) Select PALAGENT → Import for legacy NW support
Step 5:  (Optional) Select PALODATA → Import for OData/ODP extraction
```

**Success indicator:** All four components at Release 200, Level 0036 with status *"The Add-on rel. was installed successfully."*

### Phase 2: Post-Installation Wizard

After installation, run `/n/PALANTIR/POST_INST` — a 10-step configuration wizard:

| Step | Action | Details |
|---|---|---|
| 1 | Directory Correction | Fix installation directory paths |
| 2 | SICF Service Activation | Activate `/sap/palantir/*` services |
| 3 | Role Generation | Generate authorization roles |
| 4 | Role Assignment | Assign roles to Foundry service user |
| 5 | Parameter Configuration | **Set resource check thresholds** (see below) |
| 6 | ICM Verification | Verify HTTPS endpoint is configured |
| 7-10 | SLT Setup | Configure SLT for change data capture |

**Resource Check Thresholds (Step 5):**

```
CPU Load:              80  (percentage)
CPU User:              80  (percentage)
Memory Free:            5  (percentage)
Min Background Process: 1
Min DIA Process:        1
```

> **Why this matters:** Before every data page request, the connector checks these against actual system performance. If your SAP system is gasping for memory during a month-end close, the connector **backs off and retries later**. This is SAP Basis-level awareness that external connectors like ADF's Self-Hosted Integration Runtime simply don't have.

**Verify resource endpoint:**
```
https://<sap-server>:<port>/sap/palantir/system?obj=resource
```

### Phase 3: Cloud-Side Connectivity

1. **Create Data Connection** in Foundry → New Source → SAP ERP
2. **Configure connection:**
   - Protocol: HTTPS
   - Domain: Your SAP system's public IP or DNS hostname
   - Port: 50000 (HTTP) or 44300 (HTTPS)
   - Authentication: Basic (SAP service user)
   - Gateway: Enable for legacy NW systems (uses PALAGENT)
3. **Create Network Egress Policy** → Assign to this source connection
4. **Explore Source** → Browse SAP tables by module workflow
5. **Configure Sync** → Select table → Choose transaction type (Snapshot/Append/Update)

---

<a name="the-21-transaction-codes"></a>
## The 21 Transaction Codes

Query `SE16 → TSTC → /PALANTIR/*` to see all custom transaction codes installed by the connector:

| Transaction Code | Purpose | Category |
|---|---|---|
| `/PALANTIR/COCKPIT` | Main monitoring and admin cockpit | Operations |
| `/PALANTIR/PARAM` | Configuration parameters | Configuration |
| `/PALANTIR/MASK` | Data masking configuration (GDPR) | Security |
| `/PALANTIR/MGR` | Migration program | Migration |
| `/PALANTIR/INC_TEST` | Incremental simulation testing | Testing |
| `/PALANTIR/PREFILTER` | Pre-filter maintenance | Data Filtering |
| `/PALANTIR/POST_INST` | Post-installation wizard | Installation |
| `/PALANTIR/BACKUP` | Backup configuration | Housekeeping |
| `/PALANTIR/RESTORE` | Restore configuration | Housekeeping |
| `/PALANTIR/HOUSEKEEP` | Housekeeping program | Housekeeping |
| + 11 more | Various cockpit variants, monitoring, logging | Various |

> This is not a thin connector. Someone clearly thought through the operational lifecycle — migration tooling, GDPR data masking, incremental simulation testing, backup/restore, and a dedicated health monitoring cockpit.

---

<a name="the-connector-cockpit"></a>
## The Connector Cockpit

Access via `/n/PALANTIR/COCKPIT` — the central hub for Basis admins and data engineers.

**Administration Tab:**
- Maintain Configuration Table
- Set Default Configuration Parameters
- User Authorization Check

**Monitoring Tabs:**
- Data Transfer Monitor (active + historical extractions)
- Extraction Monitor
- Application Logs

**Health Check Tab — 7 diagnostics in one execution:**

| Check | What It Validates |
|---|---|
| Authorization | Service user permissions |
| ICM | HTTPS endpoint and SSL configuration |
| SLT | Change data capture readiness |
| Remote Agent | PALAGENT RFC connectivity |
| Housekeeping | Log cleanup and maintenance status |
| Connector Resource | CPU, memory, process availability |
| Agent Resource | Remote agent system health |

**Additional Tabs:** Clear Logs, Sensitive Data & Prefilter, Troubleshooting

---

<a name="hyperauto"></a>
## HyperAuto — Software-Defined Data Integration

HyperAuto V2 is Palantir's pipeline automation engine. It reads SAP's data dictionary metadata and generates complete Spark transformation pipelines automatically.

**How it works:**

1. **Classifies SAP tables** into three categories:
   - `OBJECT` — Master data (MARA, VBAK, EKKO, KNA1)
   - `METADATA` — Data dictionary tables
   - `CUSTOMIZATION` — Text/enrichment tables (MAKT, T001)

2. **Generates a 4-stage pipeline:**
   - **Cleaning** — Data type normalization, null handling
   - **Deduplication** — Remove duplicate records
   - **Enrichment** — Auto-joins text tables (MAKT→MARA, T001→company codes)
   - **Renaming** — `MATNR` becomes `Material Number` using data dictionary metadata

3. **Auto-enrichment mapping:**

| SAP Tables | Ontology Object | Auto-Enriched With |
|---|---|---|
| VBAK / VBAP | Sales Order | Customer name, material descriptions |
| EKKO / EKPO | Purchase Order | Vendor name, plant descriptions |
| MARA / MAKT | Material | UoM text, material group descriptions |
| KNA1 | Customer | Country text, region descriptions |
| BSEG / BKPF | Financial Document | Company code name, GL account text |

> If you've ever handed a Power BI developer a dataset full of BUKRS, WERKS, and MATNR and watched their eyes glaze over, you understand this pain at a cellular level. HyperAuto's automatic renaming is something I've wished Azure Data Factory would do for years.

---

<a name="troubleshooting"></a>
## Troubleshooting Guide

### Challenge 1: Network Egress Policy Failure

**Symptom:** `"Failed to save the network egress policy. Please try again later."`

**Cause:** Sandbox and Developer Tier enrollments often have self-service egress disabled at the enrollment level.

**Resolution:**
1. Create the egress policy in Foundry's Network Policies section
2. **Critical: The policy must be explicitly assigned to your SAP source connection** — creating it alone is not sufficient
3. Go to Source → Network Connectivity → Select and apply the policy
4. If self-service egress is restricted, contact Palantir support for enrollment-level enablement

### Challenge 2: DNS Resolution Failure

**Symptom:** `SapIoException` — Foundry worker cannot resolve Azure VM hostname

**Cause:** Foundry's cloud workers run **outside** your Azure VNet and cannot resolve Azure's internal DNS names (e.g., `amit-sap-system.eastus.cloudapp.azure.com`).

**Resolution (Dev/Test):** Switch the Domain base URL from DNS hostname to SAP system's **public IP address**.

**Resolution (Production):** Deploy a **Data Connection Agent** inside your Azure VNet:
- Runs on a Linux VM in your VNet
- Initiates outbound-only HTTPS to Foundry
- Resolves internal DNS natively
- Eliminates need for public IP exposure

### Challenge 3: Incorrect Table Name

**Symptom:** `"ZDMO_SOI is not an active table in SAP repository."`

**Cause:** SAP Developer Edition (A4H) uses EPM demo tables with `SNWD_*` naming convention, not `ZDMO_*`.

**Resolution:** Verify table names in `SE16` before configuring syncs. Common EPM table mappings:

| Expected | Actual (EPM Demo) | Description |
|---|---|---|
| ZDMO_SOI | `SNWD_SO_I` | Sales Order Items |
| ZDMO_SO | `SNWD_SO` | Sales Order Header |
| ZDMO_BPA | `SNWD_BPA` | Business Partners |
| ZDMO_PD | `SNWD_PD` | Product Data |

### Challenge 4: SICF Services Not Active

**Symptom:** HTTP 404 or connection refused when Foundry tries to reach SAP

**Resolution:**
```
1. Transaction SICF
2. Navigate to /sap/palantir/*
3. Right-click → Activate Service (for each inactive service)
4. Verify: https://<sap-server>:<port>/sap/palantir/system?obj=resource
```

### Challenge 5: SAP Note 3255746 — ODP API Restriction

**Impact:** SAP Note 3255746 (February 2024) prohibits third-party use of ODP RFC modules — directly impacting ADF's SAP CDC connector and 1,700+ customers.

**Why Foundry is unaffected:** Palantir's ABAP add-on uses its own HTTPS-based extraction engine (PALCONN), not SAP's ODP RFC modules. This provides resilience to this restriction.

---

<a name="comparison"></a>
## Azure Data Factory vs Palantir Foundry

> **Important context:** ADF has seven SAP connectors and they work. For straightforward SAP-to-Power-BI reporting pipelines, ADF is cost-effective and gets the job done. But there are gaps worth understanding.

| Dimension | Palantir Foundry | Azure Data Factory |
|---|---|---|
| **Write-back to SAP** | Full BAPI/RFC with OAuth 2.0, named-user attribution, audit trail | No application-layer write-back. HANA connector has DB-level sinks only |
| **Semantic Understanding** | Auto-reads SAP data dictionary, joins text tables, renames fields | Treats SAP as opaque database. Columns stay as BUKRS, MATNR |
| **Multi-ERP Consolidation** | Infers relationships across SAP instances, identifies duplicates | No cross-instance intelligence. Manual mapping per system |
| **System Health Awareness** | Checks CPU, memory, DIA processes before every extraction page | Self-Hosted IR has no SAP system awareness |
| **Pipeline Automation** | HyperAuto generates complete pipelines from SAP metadata in hours | Manual pipeline per table, manual schema mapping |
| **Cost** | Enterprise licensing (typically millions/year) | Pennies per pipeline execution |
| **ODP Restriction Impact** | Unaffected (uses own HTTPS extraction) | SAP CDC connector impacted by SAP Note 3255746 |

**Where Microsoft Wins:**
- Basic SAP reporting with a few tables in Power BI
- SAP HANA direct SQL queries for S/4HANA
- Nightly batch loads into Synapse
- **Cost** — ADF runs for pennies while Palantir runs millions/year
- If you're not building operational applications on top of the data, ADF is the right call

**Where Foundry Wins:**
- Complex SAP data migration (5, 10, 20+ ERP instances)
- Operational intelligence with simulation, AI, and write-back
- Production-floor applications (Workshop)
- Digital twin strategies requiring semantic understanding of SAP data
- GDPR-compliant data extraction with built-in masking

**Coexistence is real:** Foundry's native connectors include OneLake/ABFS, Synapse, Cosmos DB, Power BI XMLA, and Dynamics 365. Microsoft Fabric has a reciprocal Palantir Foundry connector. AIP runs Azure OpenAI models within Ontology. This isn't either/or — it's complementary.

---

<a name="customer-stories"></a>
## Customer Stories

### Stellantis — Supply Chain Digital Twin
14 brands' SAP instances unified into one digital twin. Supply chain teams simulate thousands of disruption scenarios in real-time. Partnership renewed for 5 additional years (March 2026).

### Lear Corporation — Manufacturing Ops
11,000 employees use Palantir daily on production floors. Warp Speed + AIP across global manufacturing. IDEA program saved **$30M+** in H1 2025.

### Defense — SAP NS2 + Palantir
RISE with SAP + Foundry + AIP on Azure Government. FedRAMP High, IL5/IL6, ITAR-compliant. Only classified-cloud-certified SAP data integration with operational AI.

### M&A Harmonization — 20 ERPs to S/4HANA
Migrated 20 legacy ERPs using Foundry with Migration Assistant, Alerting Dashboard, and Data Object Registry. Six business users built pipelines independently after 2 months.

---

<a name="best-practices"></a>
## Best Practices

### Security & Network

- **Use HTTPS in production.** Configure SAP ICM via `SMICM` profile parameters, generate certificates in `STRUST`. HTTP is fine for sandbox only.
- **Deploy a Data Connection Agent** inside your Azure VNet. Outbound-only HTTPS, internal DNS resolution, no public IP exposure.
- **Azure Private Link** is supported for fully private connectivity.

### Installation & Configuration

- **Always install PALANTIR first.** SAINT enforces dependency order — don't fight it.
- **Run the Post-Installation Wizard completely.** All 10 steps matter. Resource thresholds protect system performance. ICM verification ensures HTTPS. SLT steps enable CDC.
- **Validate SICF services** after installation: verify `/sap/palantir/*` are active in transaction `SICF`.

### Data Extraction

- **Start with Snapshot syncs** for initial testing. Move to Append/Update after validation.
- **Verify table names in SE16** before configuring syncs. EPM demo tables use `SNWD_*`, not `ZDMO_*`.
- **Configure SLT** for near real-time CDC when ready for production workloads.
- **Use the Connector Cockpit** (`/n/PALANTIR/COCKPIT`) for monitoring — make the Health Check tab part of your Basis team's routine.

### Performance

- **Resource check thresholds are your friend.** CPU Load 80, CPU User 80, Memory Free 5% prevents extraction during peak loads.
- **Monitor via browser:** `https://<sap-server>:<port>/sap/palantir/system?obj=resource`

---

## Repo Structure

```
Palantir-SAP-Migrate-tool/
├── README.md                          # This file - complete guide
├── LICENSE                            # MIT License
├── docs/
│   ├── INSTALLATION.md               # Detailed installation walkthrough
│   ├── ARCHITECTURE.md               # Azure architecture deep dive
│   ├── TROUBLESHOOTING.md            # Extended troubleshooting guide
│   ├── ADF-VS-FOUNDRY.md             # Detailed comparison matrix
│   ├── HYPERAUTO.md                  # HyperAuto pipeline automation
│   └── DISCLAIMER.md                 # Full disclaimer
├── configs/
│   ├── resource-thresholds.json      # Default resource check configuration
│   ├── sicf-services.txt             # List of SICF services to activate
│   └── sap-tables-epm-mapping.json   # EPM demo table name mappings
├── scripts/
│   ├── verify-sicf-services.sh       # Script to verify SICF activation
│   ├── check-resource-endpoint.sh    # Test SAP resource endpoint
│   └── validate-connection.sh        # End-to-end connectivity test
└── images/
    ├── banner-ai-kitchen.png         # LinkedIn banner
    ├── banner-ai-kitchen-2.png       # LinkedIn banner variant
    └── hero-banner.png               # Repo hero image
```

---

<a name="resources--references"></a>
## Resources & References

### Official Documentation
1. [SAP Connector Overview — Palantir Foundry Docs](https://www.palantir.com/docs/foundry/sap/)
2. [SAP Add-on Download](https://www.palantir.com/docs/foundry/sap/download-sap-addon)
3. [SAP Add-on Installation Guide](https://www.palantir.com/docs/foundry/sap/install-sap-addon/)
4. [Supported Sync Types](https://www.palantir.com/docs/foundry/sap/sync-types/)
5. [SAP Architecture Reference](https://www.palantir.com/docs/foundry/sap/architecture/)
6. [Configure SAP SLT](https://www.palantir.com/docs/foundry/sap/configure-slt/)
7. [SAP FAQ](https://www.palantir.com/docs/foundry/sap/faq/)
8. [Connector Cockpit](https://www.palantir.com/docs/foundry/sap/cockpit/)
9. [SAP Writeback with OAuth 2.0](https://www.palantir.com/docs/foundry/sap/writeback/)
10. [HyperAuto (SDDI) Overview](https://www.palantir.com/docs/foundry/sap/hyperauto/)

### Azure & Microsoft
11. [Foundry on Microsoft Azure — Palantir Blog](https://www.palantir.com/offerings/foundry/azure/)
12. [Palantir and Microsoft Classified Cloud Partnership (Aug 2024)](https://news.microsoft.com/2024/08/)
13. [Azure Private Link for Foundry](https://www.palantir.com/docs/foundry/networking/private-link/)
14. [Entra ID SAML Authentication](https://www.palantir.com/docs/foundry/authentication/saml/)

### Customer References
15. [Stellantis 5-Year Partnership Renewal (Mar 2026)](https://www.businesswire.com/)
16. [Lear Corporation Manufacturing Partnership](https://www.wardsauto.com/)
17. [SAP NS2 and Palantir Public Sector](https://www.sapns2.com/)
18. [ERP Data Migration on Foundry (Unit8 Case Study)](https://unit8.com/)

### SAP Notes
19. [SAP Note 3255746 — ODP API Third-Party Restriction (Feb 2024)](https://launchpad.support.sap.com/)
20. [SAP-Palantir Partnership, SAPPHIRE 2025](https://news.sap.com/)

### Related Blog Post
21. [Saturday AI Kitchen: I Took Palantir's SAP Connector Apart — Amit Lal, LinkedIn](https://www.linkedin.com/pulse/saturday-ai-kitchen-i-took-palantirs-sap-connector-apart-amit-lal--z0slc/)

---

## Contributing

Found an issue? Have a better troubleshooting tip? Contributions are welcome!

1. Fork the repo
2. Create a feature branch (`git checkout -b feature/your-improvement`)
3. Commit your changes
4. Push to the branch
5. Open a Pull Request

---

## Author

**Amit Lal** — SAP on Azure Architect | Microsoft

- [LinkedIn](https://www.linkedin.com/in/intamitlal/)
- [GitHub](https://github.com/amitlals)

*The curiosity hasn't worn off yet. Back to the AI Kitchen — there's more to explore.*

---

<p align="center">
  <sub>Built with curiosity from the AI Kitchen | April 2026</sub>
</p>
