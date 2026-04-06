# HyperAuto V2 — Software-Defined Data Integration

## Overview

HyperAuto V2 is Palantir's Software-Defined Data Integration (SDDI) engine. Think of it as an intelligent pipeline generator that reads SAP's data dictionary metadata and automatically produces complete Spark transformation pipelines — the kind of work that typically takes weeks of manual effort.

## How It Works

### Step 1: Table Classification

HyperAuto automatically classifies every SAP table into one of three categories:

| Category | Description | Examples |
|---|---|---|
| **OBJECT** | Master and transactional data | MARA (Materials), VBAK (Sales Orders), EKKO (Purchase Orders), KNA1 (Customers) |
| **METADATA** | Data dictionary tables | DD03L (Table Fields), DD04T (Data Elements), TADIR (Repository Objects) |
| **CUSTOMIZATION** | Text and enrichment tables | MAKT (Material Texts), T001 (Company Codes), T005T (Country Texts) |

### Step 2: Four-Stage Pipeline Generation

For each OBJECT table, HyperAuto generates a pipeline with four stages:

1. **Cleaning** — Data type normalization, null handling, encoding fixes
2. **Deduplication** — Identifies and removes duplicate records based on key fields
3. **Enrichment** — Automatically joins text/customization tables:
   - MAKT joins to MARA (material descriptions in user's language)
   - T001 joins to company code fields (company names)
   - T005T joins to country codes (country names)
   - TCURR/TCURX joins for currency conversion context
4. **Renaming** — Uses data dictionary metadata to rename cryptic SAP fields:
   - `MATNR` → `Material Number`
   - `BUKRS` → `Company Code`
   - `WERKS` → `Plant`
   - `KUNNR` → `Customer Number`
   - `LIFNR` → `Vendor Number`

### Step 3: Auto-Enrichment Mapping

| SAP Tables | Ontology Object | Auto-Enriched With |
|---|---|---|
| VBAK / VBAP | Sales Order | Customer name, material descriptions, currency text |
| EKKO / EKPO | Purchase Order | Vendor name, plant descriptions, purchasing group text |
| MARA / MAKT | Material | UoM text, material group descriptions, material type text |
| KNA1 | Customer | Country text, region descriptions, industry text |
| BSEG / BKPF | Financial Document | Company code name, GL account text, fiscal year |
| LIKP / LIPS | Delivery | Shipping point text, route descriptions |

## Ontology Layer

Beyond pipeline automation, HyperAuto feeds into Foundry's **Ontology** — a semantic layer that models SAP data as connected business objects rather than flat tables.

In the Ontology:
- A purchase order isn't just a row in EKKO — it's connected to vendors, materials, production orders, shipments, and financial documents
- A material isn't just MARA — it's linked to BOMs, routings, stock levels, purchase history, and quality records

This semantic web enables AI queries like:
- *"What happens to our production schedule if this supplier is disrupted?"*
- *"Which customers have declining order frequency but increasing returns?"*
- *"Show me the complete lineage from raw material to finished goods delivery"*

## Why This Matters

If you've built SAP data pipelines manually, you know the pain:
- Figuring out which text tables join to which master data
- Why `MAKT` needs to be on everything
- Why German descriptions keep appearing instead of English
- Explaining to a Power BI developer what `BUKRS`, `WERKS`, and `MATNR` mean

HyperAuto automates the work that typically consumes weeks of a data engineer's time during SAP migration or analytics projects.
