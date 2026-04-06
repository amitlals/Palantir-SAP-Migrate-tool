# Azure Architecture Deep Dive

## Infrastructure Overview

Palantir Foundry on Azure runs on **Palantir Rubix** — a hardened Kubernetes substrate deployed on Azure Virtual Machines. The architecture is designed for enterprise-grade security, compliance, and performance.

## Components

### SAP Side (Customer-Managed)

- **SAP NetWeaver AS ABAP** — Hosts the Palantir ABAP add-on (PALANTIR, PALCONN, PALAGENT, PALODATA)
- **ICM (Internet Communication Manager)** — Serves HTTPS endpoints for Foundry connectivity
- **SLT (SAP Landscape Transformation)** — Provides change data capture for real-time extraction

### Azure Networking

- **Data Connection Agent** — Linux VM running inside the customer's Azure VNet
  - Initiates **outbound-only HTTPS** to Foundry
  - Resolves internal Azure DNS natively
  - No inbound ports required
- **Azure Private Link** — Fully supported for private connectivity between VNet and Foundry
- **NSG Rules** — Outbound HTTPS (443) to Foundry endpoints only

### Palantir Foundry (Palantir-Managed on Azure)

- **Rubix** — Hardened Kubernetes substrate on Azure VMs
- **Azure Blob Storage** — Data-at-rest with FIPS 140-2 encryption
- **Ephemeral Compute** — 48-hour lifecycle nodes; no persistent data on compute
- **Entra ID** — Authentication via SAML 2.0

## Data Flow

```
SAP System (ABAP)
    │
    │  HTTPS via ICM
    │  (Resource checks before each page)
    ▼
Data Connection Agent (Azure VNet)
    │
    │  Outbound HTTPS only
    │  (Azure Private Link supported)
    ▼
Palantir Foundry (Rubix on Azure)
    │
    ├── Raw Data Layer (Azure Blob, FIPS 140-2)
    ├── HyperAuto V2 (Pipeline Automation)
    ├── Ontology (Semantic Business Objects)
    └── Workshop (Operational Applications)
```

## Compliance Certifications

| Certification | Date | Environment |
|---|---|---|
| FedRAMP High | December 2024 | Azure Commercial |
| DoD IL4 | April 2023 | Azure Government |
| DoD IL5 | April 2023 | Azure Government |
| DoD IL6 | Available | Azure Government Secret |
| Azure OpenAI in Classified | August 2024 | First partner deployment |

## Azure Marketplace

Palantir Foundry is available on **Azure Marketplace** with:
- MACC (Microsoft Azure Consumption Commitment) credit eligibility
- Simplified procurement through existing Azure EA/MCA agreements
- Integration with Azure cost management

## Coexistence with Microsoft Data Platform

Foundry doesn't replace the Microsoft data stack — it complements it:

| Foundry Connector | Integration |
|---|---|
| OneLake / ABFS | Direct read/write to Fabric lakehouse |
| Synapse Analytics | SQL-based data exchange |
| Cosmos DB | NoSQL integration |
| Power BI XMLA | Direct dataset push |
| Dynamics 365 | Business application data |
| Microsoft Fabric | Reciprocal Palantir Foundry connector |
| Azure OpenAI | AIP runs Azure OpenAI models within Ontology |

## Production Deployment Recommendations

1. **Always use a Data Connection Agent** — never expose SAP systems directly to the internet
2. **Enable HTTPS on SAP ICM** — configure via SMICM, certificates via STRUST
3. **Use Azure Private Link** — for fully private connectivity
4. **Deploy in paired regions** — for disaster recovery
5. **Monitor via Azure Monitor** — integrate Foundry agent VM metrics
