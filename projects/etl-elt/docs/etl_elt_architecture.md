
# ETL / ELT Data Engineering Project
## Technical Architecture Document

**Project:** Data Engineering Portfolio  
**Author:** Diego Quiñones  
**Database:** DuckDB  
**Languages:** Python, SQL  
**Execution environment:** Windows 11, PowerShell, Visual Studio Code  
**Status:** Implemented and validated locally  
**Batch ID (documented baseline):** `42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3`  
**Unified lineage test batch:** `11111111-1111-4111-8111-111111111111`

---

## 1. Project Overview

This project implements an end-to-end ETL / ELT pipeline designed to simulate a financial data integration and reporting environment.

The solution processes synthetic financial data, applies data quality controls, isolates invalid records, constructs a dimensional data model, and exposes analytical reporting views.

The architecture incorporates centralized execution auditing, operational metrics, event logging, batch-level traceability, and parent-child execution lineage.

The project also includes a local cloud-storage simulation based on Parquet files. Curated datasets, quality results, quarantine records, and audit information are exported into a structured storage layout and consumed independently using DuckDB.

### Main objectives

- Build a modular ETL / ELT architecture.
- Process multiple financial data entities.
- Implement data quality validation and quarantine mechanisms.
- Construct a dimensional model using facts and dimensions.
- Develop analytical reporting views.
- Implement centralized execution auditing and lineage.
- Maintain batch-level traceability across processing stages.
- Export analytical datasets in Parquet format.
- Validate exported data independently of the original DuckDB database.
- Provide measurable processing and reconciliation results.

---

## 2. Technology Stack

| Technology | Purpose |
|---|---|
| Python | Data generation, ETL processing, validation and orchestration logic |
| DuckDB | Analytical database and local data storage |
| SQL | Data transformations and reporting |
| Pandas | Data handling and processing |
| Parquet | Columnar analytical data storage |
| ZSTD | Parquet compression |
| PowerShell | Execution environment |
| Visual Studio Code | Development environment |
| Git / GitHub | Source code and portfolio version control |

The project uses DuckDB as its analytical database, avoiding the need for a separate database server or virtualization environment.

The current implementation runs locally. Cloud services are documented as target deployment options and are not represented as deployed infrastructure.

---

## 3. High-Level Architecture

The implemented solution follows this processing sequence:

```text
                  SYNTHETIC SOURCE DATA
                           |
                           v
                     DATA GENERATION
                           |
                           v
                        STAGING
                           |
                           v
                STAGING DATA QUALITY
                           |
                           v
                       QUARANTINE
                           |
                           v
                          CORE
                           |
                           v
                       REPORTING
                           |
                           v
                  CENTRALIZED AUDIT
                           |
                           v
                 CLOUD STORAGE EXPORT
                           |
                           v
                  PARQUET DATASETS
                           |
                           v
                 INDEPENDENT CONSUMER
                           |
                           v
                 DATA VALIDATION
                           |
                           v
                ANALYTICAL CONSUMPTION
```

The processing stages are supported by a centralized audit mechanism that records executions, metrics, operational events, and dependencies.

The Parquet consumer reads the exported files and validates their contents without requiring access to the original ETL database.

---

## 4. Data Processing Layers

### 4.1 Source Data Generation

Synthetic financial data is generated to simulate a financial trading and reporting environment.

The project processes five entities:

| Entity | Generated records |
|---|---:|
| Counterparties | 15 |
| Instruments | 10 |
| Trades | 100 |
| Market prices | 310 |
| Cashflows | 100 |
| **Total** | **535** |

The generator assigns a Batch ID to the generated records and supports controlled execution using an explicit batch identifier.

### 4.2 STAGING Layer

STAGING is the initial persistence layer for generated source records.

Its purpose is to:

- Load source data into DuckDB.
- Preserve the batch identifier.
- Maintain source-file traceability.
- Provide consistent input for validation.
- Record loading metrics.
- Associate the execution with the source-generation execution.

Five source entities are loaded, with a total of 535 records in the documented baseline batch.

### 4.3 STAGING Data Quality

The data quality stage evaluates incoming records using validation rules.

The validation framework checks conditions such as:

- Expected source volumes.
- Duplicate business identifiers.
- Referential integrity.
- Invalid numerical values.
- Negative amounts or prices.
- Trade and cashflow relationships.
- Invalid trade and maturity dates.

Baseline execution results:

| Metric | Result |
|---|---:|
| Validation rules | 18 |
| Passed rules | 12 |
| Failed rules | 6 |
| Failed records reported | 6 |

The six detected quality failures are intentional test cases in the synthetic dataset.

A successful validation execution means that the quality-control process completed and recorded its findings. It does not mean that every source record passed validation.

### 4.4 QUARANTINE Layer

QUARANTINE separates valid and rejected records.

It prevents invalid source records from entering the CORE layer.

Baseline reconciliation:

| Entity | Source | Valid | Rejected |
|---|---:|---:|---:|
| Counterparties | 15 | 15 | 0 |
| Instruments | 10 | 10 | 0 |
| Trades | 100 | 97 | 3 |
| Market prices | 310 | 309 | 1 |
| Cashflows | 100 | 96 | 4 |
| **Total** | **535** | **527** | **8** |

The resulting datasets are prepared in CORE READY tables and used as the trusted input for CORE construction.

The rejected records are retained in quarantine tables for traceability and investigation.

### 4.5 CORE Layer

CORE is the structured analytical data layer.

It uses a dimensional model composed of dimension tables and fact tables.

**Dimension tables**

| Table | Records | Description |
|---|---:|---|
| `dim_counterparty` | 15 | Counterparty master data |
| `dim_instrument` | 10 | Financial instrument master data |

**Fact tables**

| Table | Records | Description |
|---|---:|---|
| `fact_trade` | 97 | Validated trade transactions |
| `fact_market_price` | 309 | Validated market prices |
| `fact_cashflow` | 96 | Validated cashflow transactions |

CORE reconciliation results:

- Source records: 527.
- CORE records: 527.
- Orphan trades: 0.
- Orphan cashflows: 0.
- Referential integrity: PASS.

The CORE layer preserves source batch information and records CORE processing metadata.

### 4.6 REPORTING Layer

REPORTING exposes analytical views built from CORE dimensions and facts.

Five reporting views were implemented:

| View | Records | Purpose |
|---|---:|---|
| `vw_trade_reporting` | 97 | Trade-level reporting |
| `vw_counterparty_exposure` | 15 | Gross and net counterparty exposure |
| `vw_market_price_analysis` | 10 | Latest and previous market prices |
| `vw_cashflow_reporting` | 96 | Cashflow and payment alerts |
| `vw_portfolio_kpis` | 1 | Consolidated portfolio indicators |

The views provide analytical information without duplicating the underlying CORE tables.

### 4.7 Cloud Storage and Parquet Layer

The project implements a local cloud-storage simulation using a structured directory layout and Parquet files.

The export process publishes datasets from the DuckDB database into separate storage zones.

The exported content includes:

- CORE datasets.
- REPORTING views.
- CORE READY datasets.
- QUARANTINE records.
- Data quality results.
- Centralized audit tables.

Parquet files use ZSTD compression.

The export process generates a manifest containing object metadata, record counts, and validation results.

This implementation demonstrates cloud-ready data publication locally. It does not represent a live deployment to Azure Data Lake Storage or Amazon S3.

### 4.8 Independent Parquet Consumption

The project includes a consumer script that reads the exported Parquet objects independently.

The consumer performs checks such as:

- Manifest availability and validity.
- Object inventory reconciliation.
- File existence.
- File path validation.
- Record count reconciliation.
- Column availability.
- Duplicate object detection.
- Dataset group validation.

DuckDB is used in memory to create views directly over Parquet files.

The consumer does not require access to the original `etl_elt.duckdb` database.

This validates the portability of the exported datasets and separates data production from analytical consumption.

---

## 5. Data Model

The CORE model uses two dimensions and three fact tables.

```text
              dim_counterparty
                      |
                      |
                      v
                  fact_trade
                      |
                      |
                      v
                fact_cashflow


               dim_instrument
                      |
              +-------+-------+
              |               |
              v               v
          fact_trade    fact_market_price
```

The model supports trade analysis, counterparty exposure, market price analysis, and cashflow reporting.

The reporting views consume the CORE model and expose business-oriented analytical datasets.

---

## 6. Centralized Audit Architecture

A centralized audit manager was implemented in:

`scripts/common/audit_manager.py`

It manages four central audit tables.

| Table | Responsibility |
|---|---|
| `etl_execution_audit` | Execution metadata and status |
| `etl_execution_metrics` | Quantitative execution metrics |
| `etl_execution_logs` | Events and execution messages |
| `etl_execution_lineage` | Parent-child execution relationships |

### 6.1 Execution stages

The processing chain includes:

1. `GENERATE_DATA`
2. `STAGING`
3. `STAGING_DATA_QUALITY`
4. `QUARANTINE`
5. `CORE`
6. `REPORTING`

Each stage records its execution status, timestamps, duration, batch identifier, and associated metrics.

### 6.2 Execution lineage

The unified lineage test validated the following dependency chain:

```text
GENERATE_DATA
      |
      v
   STAGING
      |
      v
STAGING_DATA_QUALITY
      |
      v
 QUARANTINE
      |
      v
    CORE
      |
      v
  REPORTING
```

The six executions used the same Batch ID:

`11111111-1111-4111-8111-111111111111`

All six stages completed with status `SUCCESS` in the isolated lineage test.

The parent-child execution relationships were registered in centralized audit.

### 6.3 Batch-level traceability

The pipeline uses a common Batch ID to associate generated source data and subsequent processing stages.

The batch identifier is propagated through the processing chain rather than independently generated by each downstream stage.

This supports:

- Batch-level reconciliation.
- Execution traceability.
- Parent-child lineage.
- Consistent audit queries.
- Controlled test execution.

The original baseline batch and the isolated lineage test batch are separate executions and must not be treated as the same processing run.

---

## 7. Data Quality and Reconciliation Results

The project applies validation at different points in the processing flow.

### 7.1 STAGING validation

| Metric | Result |
|---|---:|
| Total validation rules | 18 |
| Passed | 12 |
| Failed | 6 |
| Failed records reported | 6 |

The six failures represent intentional quality test cases.

### 7.2 QUARANTINE reconciliation

| Metric | Result |
|---|---:|
| Source records | 535 |
| Valid records | 527 |
| Rejected records | 8 |
| Reconciliation | PASS |

### 7.3 CORE reconciliation

| Metric | Result |
|---|---:|
| CORE records | 527 |
| Orphan trades | 0 |
| Orphan cashflows | 0 |
| Referential integrity | PASS |

### 7.4 REPORTING validation

REPORTING executes 32 validation rules.

The validation framework checks:

- Reporting view availability.
- Expected record counts.
- Null identifiers.
- Duplicate identifiers.
- Referential integrity.
- Reporting-to-CORE reconciliation.
- Portfolio KPI consistency.
- Financial amount reconciliation.

| Metric | Result |
|---|---:|
| Total validation rules | 32 |
| Passed | 32 |
| Failed | 0 |
| Execution errors | 0 |

**Overall status: PASS**

The validation results are also persisted in centralized audit.

---

## 8. Portfolio KPI Layer

The portfolio KPI view consolidates key financial indicators.

Verified results for the documented baseline batch:

| KPI | Value |
|---|---:|
| Total counterparties | 15 |
| Total instruments | 10 |
| Total trades | 97 |
| Net notional | 250,045,543.26 |
| Gross notional | 250,045,543.26 |
| Total cashflows | 96 |
| Outstanding cashflows | 57 |
| Overdue cashflows | 5 |

These indicators are generated from CORE dimensions and facts.

The notional values are expressed in the source data's numeric units. The KPI view does not perform currency conversion or consolidate amounts into a common currency.

---

## 9. Cloud Storage Export and Consumption Results

The project implements a local Parquet export and consumption workflow.

### 9.1 Export inventory

The extended export contains 24 Parquet objects distributed across the following groups:

- Curated CORE.
- Curated REPORTING.
- CORE READY.
- QUARANTINE.
- DATA QUALITY.
- CENTRAL AUDIT.

The extended manifest is stored at:

`projects/etl-elt/data/cloud_storage/metadata/42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3/extended_export_manifest.json`

Verified manifest results:

| Metric | Result |
|---|---:|
| Declared objects | 24 |
| Actual objects | 24 |
| Declared aggregate records | 1,438 |
| Calculated aggregate records | 1,438 |
| Object validation | PASS |
| Manifest reconciliation | PASS |

The aggregate record count is the sum of records across different exported objects. It is not a distinct business-record count because the exported objects represent different tables and views.

### 9.2 Independent consumer results

The independent Parquet consumer successfully validated:

- 24 exported objects.
- 1,438 aggregate records.
- All object validations.
- All six dataset groups.
- Manifest reconciliation.
- Dataset availability and schema checks.

**Consumer overall status: SUCCESS**

The consumer uses DuckDB in memory and reads directly from Parquet files. It does not require the original ETL database.

### 9.3 Storage implementation scope

The current implementation uses local directories to simulate cloud storage zones.

It demonstrates the export structure, manifest generation, Parquet compression, and independent data consumption.

No Azure or AWS cloud resources are currently deployed.

---

## 10. Execution Evidence

### 10.1 Original baseline batch

**Batch ID:**

`42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3`

| Stage | Execution ID | Status |
|---|---|---|
| STAGING | `3db6459f-1860-48bd-8903-e990212116eb` | SUCCESS |
| STAGING_DATA_QUALITY | `dbb85288-bb07-49d8-aecd-64b70cce8336` | SUCCESS |
| QUARANTINE | `80063d98-5ce5-45a4-b4d7-2d16af2cdb40` | SUCCESS |
| CORE | `caa40cbb-a00e-4fea-a9bf-702430a7d332` | SUCCESS |
| REPORTING | `bbf7c669-b071-41d7-8657-e83c23903737` | SUCCESS |

### 10.2 Unified lineage test batch

**Batch ID:**

`11111111-1111-4111-8111-111111111111`

| Stage | Execution ID | Status |
|---|---|---|
| GENERATE_DATA | `6d4c33b0-e711-44b8-9b62-891e25b2cddb` | SUCCESS |
| STAGING | `ac20e34d-cee2-4a01-902e-d6ba54ed4570` | SUCCESS |
| STAGING_DATA_QUALITY | `fff2fb46-9352-48e6-962a-355cad413349` | SUCCESS |
| QUARANTINE | `b74e659a-8ac2-4166-bf4a-fd345a418ca1` | SUCCESS |
| CORE | `4ca64fe6-9b12-47bd-b047-35e17d0d09c8` | SUCCESS |
| REPORTING | `da875721-4ffc-457d-8805-25f9dbccb6fd` | SUCCESS |

All six executions belong to the same isolated test batch and are connected through centralized lineage.

The original baseline batch and the unified lineage test batch provide separate validation evidence.

---

## 11. Project Outcomes

The implemented solution demonstrates:

- Modular ETL / ELT processing.
- Multi-entity financial data integration.
- Batch-level processing.
- Data quality validation.
- Invalid record isolation through quarantine.
- Dimensional data modeling.
- Analytical SQL reporting.
- Financial KPI reconciliation.
- Centralized execution auditing.
- Parent-child execution lineage.
- Parquet data export.
- Manifest-based export validation.
- Independent Parquet consumption.
- Local cloud-storage simulation.

The baseline batch processed 535 generated records, retained 527 valid records in CORE, and isolated 8 rejected records.

The reporting layer contains five validated views, with 32 of 32 validation rules passing.

The extended export contains 24 Parquet objects with 1,438 aggregate records, and the independent consumer validated all six dataset groups.

---

## 12. Project Structure

Main project structure:

```text
projects/
└── etl-elt/
    ├── config/
    ├── data/
    │   ├── source/
    │   ├── staging/
    │   ├── processed/
    │   └── cloud_storage/
    │       ├── curated/
    │       │   ├── core/
    │       │   └── reporting/
    │       ├── validated/
    │       ├── quarantine/
    │       ├── quality/
    │       ├── audit/
    │       └── metadata/
    ├── database/
    │   └── etl_elt.duckdb
    ├── docs/
    │   ├── etl_elt_architecture.md
    │   ├── audit_and_lineage.md
    │   ├── cloud_architecture.md
    │   ├── data_dictionary.md
    │   ├── data_quality_and_quarantine.md
    │   └── reporting_and_kpis.md
    ├── logs/
    ├── scripts/
    │   ├── common/
    │   │   └── audit_manager.py
    │   ├── extract/
    │   │   ├── generate_data.py
    │   │   └── load_staging.py
    │   ├── transform/
    │   │   ├── validate_staging.py
    │   │   ├── build_quarantine.py
    │   │   ├── build_core.py
    │   │   └── validate_reporting.py
    │   └── load/
    │       └── consume_parquet.py
    └── sql/
        └── reporting/
            └── build_reporting.sql
```

The structure above represents the main project components. Additional configuration, validation, and export files may exist in the repository.

---

## 13. Current Project Status and Next Steps

### Implemented and validated

- Source data generation.
- STAGING ingestion.
- STAGING data quality validation.
- QUARANTINE processing.
- CORE dimensional model.
- REPORTING views and KPI validation.
- Centralized execution audit.
- Unified Batch ID and lineage test.
- Local Parquet export.
- Extended export manifest.
- Independent Parquet consumption.

### Remaining work

- Complete and reconcile the technical documentation package.
- Implement and validate the final pipeline orchestrator.
- Integrate the export and consumer stages into the orchestrated workflow when the orchestration is validated.
- Prepare final project evidence.
- Prepare the portfolio presentation.
- Review the final repository structure.

### Cloud deployment scope

Azure Data Lake Storage, Azure Data Factory, Azure Databricks, Amazon S3, AWS Glue, and other cloud services remain target architecture options.

They are not currently deployed as part of this local implementation.

---

## 14. Document Status

**Status:** Updated technical architecture documentation based on the implemented local pipeline, isolated lineage test, Parquet export, and independent consumption results.

**Primary database:** `etl_elt.duckdb`

**Baseline batch:** `42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3`

**Unified lineage test batch:** `11111111-1111-4111-8111-111111111111`

**Document:** `etl_elt_architecture.md`
