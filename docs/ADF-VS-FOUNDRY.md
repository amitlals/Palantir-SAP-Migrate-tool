# Azure Data Factory vs Palantir Foundry — Detailed Comparison

## Context

Azure Data Factory has seven SAP connectors and they work. For straightforward SAP-to-Power-BI reporting pipelines, ADF is cost-effective and reliable. This comparison is for teams evaluating more complex SAP data integration scenarios.

## Feature Comparison Matrix

| Dimension | Palantir Foundry | Azure Data Factory |
|---|---|---|
| **Connector Type** | SAP Certified ABAP Add-On (native) | Cloud-side connectors (SAP Table, SAP CDC, SAP HANA, etc.) |
| **Installation** | Installs into SAP via SAINT | No SAP-side installation (uses existing RFC/ODP) |
| **Extraction Protocol** | Own HTTPS-based engine via PALCONN | RFC (`/SAPDS/RFC_READ_TABLE2`) or ODP |
| **Write-back to SAP** | Full BAPI/RFC with OAuth 2.0, named-user attribution, audit trail | No application-layer write-back; HANA connector has DB-level sinks only |
| **Semantic Understanding** | Auto-reads SAP data dictionary, joins text tables, renames fields | Treats SAP as opaque database; columns remain as BUKRS, MATNR |
| **Multi-ERP Consolidation** | Infers relationships across SAP instances, identifies duplicates | No cross-instance intelligence; manual mapping per system |
| **System Health Awareness** | Checks CPU, memory, DIA processes before every extraction page | Self-Hosted IR has no SAP system awareness |
| **Pipeline Automation** | HyperAuto generates complete pipelines from SAP metadata | Manual pipeline per table, manual schema mapping |
| **Data Masking (GDPR)** | Built-in via `/PALANTIR/MASK` | Requires separate Azure Purview or custom logic |
| **Migration Tooling** | Dedicated `/PALANTIR/MGR` migration program | No migration-specific tooling |
| **Monitoring** | 21 T-codes + Connector Cockpit with 7 health checks | ADF Monitor + Activity Runs |
| **SAP Note 3255746 Impact** | Unaffected (own HTTPS extraction) | SAP CDC connector directly impacted |
| **Cost** | Enterprise licensing (millions/year) | Pay-per-pipeline-execution (pennies) |
| **Azure Marketplace** | Yes, MACC eligible | Native Azure service |

## When to Choose ADF

- Basic SAP reporting: extract a few tables → load into Power BI
- SAP HANA direct SQL for analytical queries on S/4HANA
- Nightly batch loads into Synapse Analytics or Data Lake
- Budget-conscious projects where cost per pipeline matters
- Teams already invested in the Microsoft data platform (Fabric, Synapse, Power BI)
- Simple, well-understood data flows that don't need semantic enrichment

## When to Choose Foundry

- **Complex SAP migrations**: Consolidating 5, 10, or 20+ legacy ERP instances into S/4HANA
- **Digital twin strategies**: Need semantic understanding of SAP business objects and relationships
- **Operational applications**: Build production-floor apps that read AND write back to SAP
- **Multi-currency, multi-language complexity**: Auto-enrichment with text tables and currency conversion
- **Compliance-heavy environments**: FedRAMP High, IL5/IL6, ITAR — classified cloud deployments
- **AI on SAP data**: AIP runs Azure OpenAI models directly on Ontology business objects

## Coexistence Architecture

These platforms are not mutually exclusive. A common pattern:

```
Foundry handles:
  ├── Complex SAP extraction (multi-ERP, semantic enrichment)
  ├── Operational applications (Workshop)
  ├── AI/ML workflows (AIP + Azure OpenAI)
  └── Write-back to SAP (BAPI/RFC)

ADF/Fabric handles:
  ├── Non-SAP data sources
  ├── Simple SAP table extracts for reporting
  ├── Orchestration of broader Azure data workflows
  └── Power BI dataset refresh

Integration points:
  ├── OneLake / ABFS (bidirectional)
  ├── Synapse Analytics (SQL)
  ├── Microsoft Fabric Foundry connector
  └── Power BI XMLA (push datasets from Foundry)
```

## SAP Note 3255746 — Impact Analysis

SAP Note 3255746 (February 2024) prohibits third-party use of ODP RFC modules. This directly impacts:

- **ADF SAP CDC Connector** — uses ODP RFC for change data capture
- **~1,700+ customers** potentially affected
- **Microsoft's response** — BDC Connect planned for ~Q3 2026

**Palantir's position:** The ABAP add-on uses its own HTTPS-based extraction engine, not SAP's ODP RFC modules. This provides structural resilience to this restriction.
