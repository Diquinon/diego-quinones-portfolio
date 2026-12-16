
# Cloud Data Architecture
## ETL / ELT Portfolio - Cloud & Analytics

**Project:** Data Engineering Portfolio  
**Author:** Diego Quiñones  
**Architecture:** Hybrid Local-Cloud  
**Primary Cloud:** Microsoft Azure  
**Alternative Cloud:** Amazon Web Services (AWS)  
**Current Processing Engine:** DuckDB  
**Storage Format:** Apache Parquet  
**Baseline Batch:** `42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3`

---

## 1. Architecture Objective

The objective is to evolve the existing ETL / ELT solution into a cloud-ready data engineering architecture.

The architecture preserves the current local processing environment while preparing cloud storage, scalable processing, data integration, and analytical consumption capabilities.

The design follows a hybrid approach:

- Local development and validation.
- Portable analytical data storage.
- Cloud-ready data organization.
- Scalable data processing.
- Analytical data consumption.
- Centralized operational traceability.

The local implementation now includes Parquet export and independent Parquet consumption validation.

No Azure or AWS resources are currently deployed. Cloud services described in this document represent the target architecture, not deployed infrastructure.

---

## 2. Current Technical Environment

The existing project provides the foundation for cloud integration.

| Component | Current technology |
|---|---|
| Operating system | Windows 11 |
| Development environment | Visual Studio Code |
| Programming language | Python |
| Database engine | DuckDB |
| Query language | SQL |
| Data processing | Python + SQL |
| Data quality | Python + DuckDB |
| Execution auditing | Centralized audit manager |
| Data model | STAGING, CORE and REPORTING |
| Source data | Synthetic financial datasets |
| Analytical storage | Apache Parquet |
| Parquet compression | ZSTD |
| Export metadata | JSON manifest |
| Independent consumption | Python + DuckDB |

The ETL / ELT pipeline and local data export workflow have been implemented and validated locally.

---

## 3. Target Architecture

The proposed architecture separates data ingestion, storage, processing, and analytical consumption.

```text
                 FINANCIAL DATA SOURCES
                           |
                           v
                  LOCAL ETL / ELT ENGINE
                     Python + DuckDB
                           |
                           v
                    DATA VALIDATION
                           |
                           v
                     CORE DATA LAYER
                           |
                           v
                    REPORTING DATA
                           |
                           v
                  PARQUET EXPORT LAYER
                           |
                           v
                  CLOUD-READY DATA ZONES
                           |
              +------------+------------+
              |                         |
              v                         v
         MICROSOFT AZURE             AWS
              |                         |
       Azure Data Lake              Amazon S3
              |                         |
       Azure Data Factory            AWS Glue
              |                         |
       Azure Databricks              Athena
              |                         |
       Azure SQL / Serving       Analytical Services
              |                         |
              +------------+------------+
                           |
                           v
                    ANALYTICAL LAYER
                         Power BI
                           |
                           v
                 DASHBOARDS AND KPIs
```

The local Parquet export and consumption components are implemented.

The cloud services shown in the diagram are proposed integration targets and have not been deployed.

---

## 4. Data Architecture Layers

### 4.1 Source Layer

Contains the original financial source datasets.

Entities:

- Counterparties.
- Instruments.
- Trades.
- Market prices.
- Cashflows.

The project uses synthetic data to demonstrate realistic financial data engineering scenarios.

### 4.2 Staging Layer

Receives the source datasets before business transformations.

Responsibilities:

- Data ingestion.
- Initial structural checks.
- Batch identification.
- Source traceability.

### 4.3 Data Quality and Quarantine

Evaluates source records before CORE processing.

Responsibilities:

- Business rule validation.
- Referential integrity checks.
- Duplicate detection.
- Rejected record isolation.
- Validation result persistence.

### 4.4 CORE Layer

Stores validated and structured business entities.

Main tables:

- `dim_counterparty`
- `dim_instrument`
- `fact_trade`
- `fact_market_price`
- `fact_cashflow`

### 4.5 Reporting Layer

Provides analytical views and portfolio indicators.

Main views:

- `vw_trade_reporting`
- `vw_counterparty_exposure`
- `vw_market_price_analysis`
- `vw_cashflow_reporting`
- `vw_portfolio_kpis`

### 4.6 Cloud Storage Layer

The cloud-ready storage layer holds analytical datasets in a portable columnar format.

Implemented format:

`Parquet`

Implemented compression:

`ZSTD`

Benefits:

- Columnar storage.
- Compression.
- Efficient analytical queries.
- Compatibility with multiple cloud platforms.
- Integration with data processing engines.
- Separation between data production and consumption.

The local export process organizes datasets into logical storage zones and generates a JSON manifest.

---

## 5. Implemented Local Parquet Export

The project includes a local export process that publishes DuckDB datasets as Parquet objects.

Implementation:

`projects/etl-elt/scripts/transform/export_cloud_parquet.py`

The export process produces:

- CORE datasets.
- REPORTING datasets.
- Validated datasets.
- Quarantine datasets.
- Data quality results.
- Audit datasets.
- Export metadata.

### 5.1 Export organization

The local cloud-ready storage structure is:

```text
cloud_storage/
|
+-- curated/
|   +-- core/
|   +-- reporting/
|
+-- validated/
|
+-- quarantine/
|
+-- quality/
|
+-- audit/
|
+-- metadata/
```

### 5.2 Export results

The extended export for the baseline batch contains:

| Export group | Objects |
|---|---:|
| CORE | 5 |
| REPORTING | 5 |
| Core-ready datasets | 5 |
| Quarantine datasets | 4 |
| Data quality results | 1 |
| Audit datasets | 4 |
| **Total** | **24** |

All exported objects use Parquet with ZSTD compression.

### 5.3 Export manifest

The extended export manifest is:

`projects/etl-elt/data/cloud_storage/metadata/42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3/extended_export_manifest.json`

The manifest contains export metadata and object-level validation information.

Verified results:

| Validation | Result |
|---|---:|
| Declared objects | 24 |
| Actual objects | 24 |
| Declared records across objects | 1,438 |
| Calculated records across objects | 1,438 |
| Object validation status | PASS |
| Manifest reconciliation | PASS |

The 1,438 records represent the sum of rows across exported objects. They are not necessarily 1,438 unique business records because different objects may contain overlapping or derived datasets.

---

## 6. Independent Parquet Consumption

The project includes an independent consumer that reads exported Parquet objects without requiring access to the original ETL DuckDB database.

Implementation:

`projects/etl-elt/scripts/load/consume_parquet.py`

The consumer uses DuckDB in-memory execution to expose Parquet files as queryable views.

### 6.1 Consumer responsibilities

The consumer validates:

- Manifest availability and structure.
- Object uniqueness.
- File path boundaries.
- Parquet file existence.
- Expected record counts.
- Expected columns.
- Object-level validation status.
- Export group reconciliation.

It also provides analytical inspection of exported data.

### 6.2 Independent execution architecture

```text
             EXTENDED EXPORT MANIFEST
                        |
                        v
                MANIFEST VALIDATION
                        |
                        v
                PARQUET OBJECT CHECK
                        |
                        v
                FILE AND SCHEMA CHECK
                        |
                        v
                DUCKDB IN-MEMORY
                        |
                        v
                 QUERYABLE VIEWS
                        |
                        v
               ANALYTICAL CONSUMPTION
```

The consumer does not require the original `etl_elt.duckdb` database.

This validates the separation between the ETL data production process and the downstream consumption process.

### 6.3 Verified consumer results

| Validation | Result |
|---|---:|
| Parquet objects processed | 24 |
| Total records across objects | 1,438 |
| Object validations passed | 24 |
| Export groups validated | 6 |
| Manifest reconciliation | PASS |
| Original ETL database required | No |

The consumer also successfully displayed exported KPIs, quarantine information, and audit lineage.

---

## 7. Microsoft Azure Architecture

Azure is the primary cloud implementation target.

| Service | Proposed responsibility |
|---|---|
| Azure Data Lake Storage Gen2 | Cloud data storage |
| Azure Data Factory | Data ingestion and pipeline orchestration |
| Azure Databricks | Distributed data processing and transformations |
| Azure SQL Database | Relational serving and analytical access |
| Power BI | Business intelligence and reporting |

### Proposed data flow

1. Publish validated Parquet datasets to Azure Data Lake.
2. Organize data into logical storage zones.
3. Use Data Factory to orchestrate data movement.
4. Use Databricks for scalable transformations when needed.
5. Expose curated data for analytical consumption.
6. Connect Power BI to the reporting layer.

The existing Parquet export structure provides a foundation for a future Azure storage integration.

The implementation will begin with the simplest viable storage and ingestion components.

No Azure deployment has been performed.

---

## 8. AWS Alternative Architecture

AWS will be documented as an equivalent alternative.

| Service | Proposed responsibility |
|---|---|
| Amazon S3 | Object storage |
| AWS Glue | Data catalog and ETL processing |
| Amazon Athena | SQL queries over data in S3 |
| Amazon Redshift | Analytical data warehouse option |
| Power BI | Business intelligence and reporting |

### Proposed data flow

1. Publish validated Parquet datasets to Amazon S3.
2. Organize datasets into logical storage zones.
3. Use Glue for cataloging and processing.
4. Use Athena for SQL-based analytical access.
5. Use Redshift when a dedicated analytical warehouse is justified.
6. Connect Power BI to the analytical serving layer.

The existing Parquet datasets are portable and can serve as the basis for a future AWS integration.

AWS is an alternative architecture in the current project scope. A production deployment is not yet implemented.

---

## 9. Data Storage Strategy

The architecture uses a logical zone-based storage organization.

| Zone | Purpose |
|---|---|
| Raw | Original source data |
| Validated | Records that passed quality controls |
| Curated | Business-ready CORE and Reporting datasets |
| Quarantine | Rejected records and validation findings |
| Quality | Data quality validation results |
| Audit | Execution metadata, metrics, logs and lineage |
| Metadata | Export manifests and related metadata |

### 9.1 Local storage structure

```text
cloud_storage/
|
+-- curated/
|   +-- core/
|   +-- reporting/
|
+-- validated/
|
+-- quarantine/
|
+-- quality/
|
+-- audit/
|
+-- metadata/
```

The storage organization preserves batch identifiers and processing metadata.

### 9.2 Cloud directory structure

Suggested cloud directory structure:

```text
financial-data/
|
+-- raw/
|   +-- counterparties/
|   +-- instruments/
|   +-- trades/
|   +-- market_prices/
|   +-- cashflows/
|
+-- validated/
|   +-- counterparties/
|   +-- instruments/
|   +-- trades/
|   +-- market_prices/
|   +-- cashflows/
|
+-- curated/
|   +-- core/
|   +-- reporting/
|
+-- quarantine/
|
+-- quality/
|
+-- audit/
|
+-- metadata/
```

The local structure is implemented. The cloud directory structure is a proposed deployment design.

---

## 10. Data Formats and Partitioning

The preferred analytical storage format is Parquet.

Current export configuration:

| Property | Value |
|---|---|
| Format | Parquet |
| Compression | ZSTD |
| Metadata | JSON manifest |
| Local consumer | DuckDB |
| Export validation | Object-level and manifest reconciliation |

Proposed partitioning dimensions:

- Entity.
- Processing date.
- Batch identifier, when justified by the workload.

Example:

```text
curated/reporting/trades/
    processing_year=2026/
        processing_month=12/
            part-000.parquet
```

Partitioning will be introduced according to data volume and query patterns.

The current synthetic dataset is small, so partitioning remains an architectural design decision rather than a performance requirement for the local database.

---

## 11. Security and Governance

The target architecture will consider:

- Identity-based access.
- Least-privilege permissions.
- Separation of development and production environments.
- Protection of credentials and secrets.
- Encryption at rest and in transit.
- Data classification.
- Audit and lineage traceability.
- Controlled access to exported datasets.

Only synthetic financial data is used in this portfolio project.

No real customer or banking information is uploaded to cloud services.

---

## 12. Cost Management Strategy

The implementation must avoid unnecessary cloud expenditure.

Principles:

- Start with free or low-cost options where available.
- Avoid permanently running compute resources.
- Stop or delete resources after testing.
- Monitor storage, processing and query costs.
- Validate pricing before deploying services.
- Avoid deploying multiple equivalent services without a clear use case.
- Prefer local validation before activating cloud services.

Cloud accounts and paid resources will only be configured after reviewing the cost implications and obtaining explicit approval.

---

## 13. Implementation Roadmap

| Phase | Activity | Status |
|---|---|---|
| 1 | Cloud architecture design | Documented |
| 2 | Data export preparation | Implemented and validated locally |
| 3 | Parquet manifest generation | Implemented and validated locally |
| 4 | Independent Parquet consumption | Implemented and validated locally |
| 5 | Azure storage integration | Pending |
| 6 | Cloud data processing | Pending |
| 7 | AWS architecture validation | Design documented |
| 8 | Power BI preparation | Pending |
| 9 | Final validation | In progress |

The implementation order may be adjusted according to account availability and cost constraints.

---

## 14. Current Implementation Status

| Component | Status |
|---|---|
| Local ETL / ELT pipeline | Implemented |
| DuckDB database | Implemented |
| CORE data model | Implemented |
| Reporting views | Implemented |
| Centralized audit | Implemented |
| Local Parquet export | Implemented |
| ZSTD compression | Implemented |
| Extended export manifest | Implemented |
| Independent Parquet consumer | Implemented |
| 24 Parquet objects validated | PASS |
| Manifest reconciliation | PASS |
| Azure account and deployment | Not configured |
| AWS account and deployment | Not configured |
| Cloud storage deployment | Pending |
| Cloud processing deployment | Pending |
| Power BI installation | Pending |
| Power BI dashboard | Pending |

---

## 15. Document Status

**Status:** Updated Cloud & Analytics architecture documentation based on implemented local Parquet export and independent consumption validation.

**Primary cloud:** Microsoft Azure.

**Alternative cloud:** Amazon Web Services.

**Local engine:** DuckDB.

**Storage format:** Apache Parquet with ZSTD compression.

**Export objects:** 24.

**Total records across exported objects:** 1,438.

**Manifest reconciliation:** PASS.

**Independent consumption:** PASS.

**Analytics target:** Power BI.

**Cloud deployment:** Pending.

**Baseline batch:** `42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3`

**Document:** `cloud_architecture.md`
