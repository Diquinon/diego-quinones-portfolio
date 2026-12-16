
# ETL / ELT Data Dictionary
## Technical Data Dictionary

**Project:** Data Engineering Portfolio  
**Author:** Diego Quiñones  
**Database:** DuckDB  
**Schema:** main  
**Database version inspected:** DuckDB 2.0.2  
**Batch documented:** `42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3`  
**Unified lineage test batch:** `11111111-1111-4111-8111-111111111111`

---

## 1. Purpose

This document describes the physical database schema used by the ETL / ELT project.

It documents:

- Physical tables and their purposes.
- Column names and data types.
- Column nullability.
- Business identifiers.
- Technical metadata.
- Audit and lineage structures.
- Data processing layers.

The definitions are based on the DuckDB `information_schema` inspection.

**Important:** NULLABLE values represent the nullability reported by DuckDB's catalog. Logical identifiers described below are not necessarily enforced physical primary keys.

---

## 2. Database Organization

The database contains 26 physical tables organized into the following groups:

| Layer / Group | Tables | Count |
|---|---|---:|
| STAGING | `stg_*` | 5 |
| CORE READY | `core_ready_*` | 5 |
| CORE | `dim_*`, `fact_*` | 5 |
| QUARANTINE | `quarantine_*` | 4 |
| DATA QUALITY | `data_quality_results` | 1 |
| CENTRAL AUDIT | `etl_execution_*` | 4 |
| LEGACY AUDIT | `etl_load_audit`, `core_execution_audit`, `quarantine_execution_audit` | 3 |
| **Total** | | **26** |

### 2.1 Physical table inventory

The following inventory was verified against `information_schema.tables`:

| # | Table |
|---:|---|
| 1 | `core_execution_audit` |
| 2 | `core_ready_cashflows` |
| 3 | `core_ready_counterparties` |
| 4 | `core_ready_instruments` |
| 5 | `core_ready_market_prices` |
| 6 | `core_ready_trades` |
| 7 | `data_quality_results` |
| 8 | `dim_counterparty` |
| 9 | `dim_instrument` |
| 10 | `etl_execution_audit` |
| 11 | `etl_execution_lineage` |
| 12 | `etl_execution_logs` |
| 13 | `etl_execution_metrics` |
| 14 | `etl_load_audit` |
| 15 | `fact_cashflow` |
| 16 | `fact_market_price` |
| 17 | `fact_trade` |
| 18 | `quarantine_cashflows` |
| 19 | `quarantine_execution_audit` |
| 20 | `quarantine_market_prices` |
| 21 | `quarantine_trades` |
| 22 | `stg_cashflows` |
| 23 | `stg_counterparties` |
| 24 | `stg_instruments` |
| 25 | `stg_market_prices` |
| 26 | `stg_trades` |

---

## 3. Common Technical Metadata

Several ingestion and CORE tables contain technical columns.

| Column | Data type | Description |
|---|---|---|
| `_source_file` | VARCHAR | Source file associated with the record. |
| `_loaded_at` | TIMESTAMP WITH TIME ZONE | Timestamp when the record was loaded. |
| `_batch_id` | VARCHAR | Identifier of the ingestion batch. |
| `_core_created_at` | TIMESTAMP WITH TIME ZONE | Timestamp when the record was created in CORE. |
| `_core_batch_id` | VARCHAR | Identifier of the CORE processing batch. |

These fields support traceability, reconciliation, and batch-level processing.

Not every table contains all five columns.

---

# 4. STAGING Layer

STAGING contains the initial records loaded from generated source files.

All five tables include source metadata and batch tracking.

## 4.1 stg_counterparties

**Purpose:** Stores source counterparty master records.

| Column | Type | Nullable | Description |
|---|---|---|---|
| counterparty_id | VARCHAR | YES | Logical counterparty identifier. |
| counterparty_name | VARCHAR | YES | Counterparty name. |
| country | VARCHAR | YES | Counterparty country. |
| base_currency | VARCHAR | YES | Base currency. |
| risk_rating | VARCHAR | YES | Counterparty risk classification. |
| status | VARCHAR | YES | Counterparty status. |
| _source_file | VARCHAR | YES | Source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Load timestamp. |
| _batch_id | VARCHAR | YES | Ingestion batch identifier. |

## 4.2 stg_instruments

**Purpose:** Stores source financial instrument records.

| Column | Type | Nullable | Description |
|---|---|---|---|
| instrument_id | VARCHAR | YES | Logical instrument identifier. |
| instrument_type | VARCHAR | YES | Instrument classification. |
| description | VARCHAR | YES | Instrument description. |
| base_currency | VARCHAR | YES | Base currency. |
| status | VARCHAR | YES | Instrument status. |
| _source_file | VARCHAR | YES | Source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Load timestamp. |
| _batch_id | VARCHAR | YES | Ingestion batch identifier. |

## 4.3 stg_trades

**Purpose:** Stores source financial trade transactions.

| Column | Type | Nullable | Description |
|---|---|---|---|
| trade_id | VARCHAR | YES | Logical trade identifier. |
| counterparty_id | VARCHAR | YES | Counterparty reference. |
| instrument_id | VARCHAR | YES | Instrument reference. |
| trade_date | DATE | YES | Trade date. |
| maturity_date | DATE | YES | Contract maturity date. |
| currency | VARCHAR | YES | Trade currency. |
| notional_amount | DOUBLE | YES | Trade notional amount. |
| trade_status | VARCHAR | YES | Trade status. |
| _source_file | VARCHAR | YES | Source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Load timestamp. |
| _batch_id | VARCHAR | YES | Ingestion batch identifier. |

## 4.4 stg_market_prices

**Purpose:** Stores source market price observations.

| Column | Type | Nullable | Description |
|---|---|---|---|
| price_id | VARCHAR | YES | Logical market price identifier. |
| instrument_id | VARCHAR | YES | Instrument reference. |
| price_date | DATE | YES | Market price date. |
| market_price | DOUBLE | YES | Observed market price. |
| price_source | VARCHAR | YES | Market data source. |
| _source_file | VARCHAR | YES | Source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Load timestamp. |
| _batch_id | VARCHAR | YES | Ingestion batch identifier. |

## 4.5 stg_cashflows

**Purpose:** Stores source cashflow transactions.

| Column | Type | Nullable | Description |
|---|---|---|---|
| cashflow_id | VARCHAR | YES | Logical cashflow identifier. |
| trade_id | VARCHAR | YES | Related trade reference. |
| payment_date | DATE | YES | Scheduled payment date. |
| currency | VARCHAR | YES | Payment currency. |
| cashflow_amount | DOUBLE | YES | Cashflow amount. |
| cashflow_type | VARCHAR | YES | Cashflow classification. |
| payment_status | VARCHAR | YES | Payment status. |
| _source_file | VARCHAR | YES | Source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Load timestamp. |
| _batch_id | VARCHAR | YES | Ingestion batch identifier. |

---

# 5. CORE READY Layer

CORE READY tables contain records prepared for CORE construction after quarantine processing.

## 5.1 core_ready_counterparties

**Purpose:** Stores valid counterparty records prepared for CORE.

| Column | Type | Nullable | Description |
|---|---|---|---|
| counterparty_id | VARCHAR | YES | Counterparty identifier. |
| counterparty_name | VARCHAR | YES | Counterparty name. |
| country | VARCHAR | YES | Country. |
| base_currency | VARCHAR | YES | Base currency. |
| risk_rating | VARCHAR | YES | Risk classification. |
| status | VARCHAR | YES | Counterparty status. |
| _source_file | VARCHAR | YES | Source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Load timestamp. |
| _batch_id | VARCHAR | YES | Source batch identifier. |

## 5.2 core_ready_instruments

**Purpose:** Stores valid instrument records prepared for CORE.

| Column | Type | Nullable | Description |
|---|---|---|---|
| instrument_id | VARCHAR | YES | Instrument identifier. |
| instrument_type | VARCHAR | YES | Instrument classification. |
| description | VARCHAR | YES | Instrument description. |
| base_currency | VARCHAR | YES | Base currency. |
| status | VARCHAR | YES | Instrument status. |
| _source_file | VARCHAR | YES | Source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Load timestamp. |
| _batch_id | VARCHAR | YES | Source batch identifier. |

## 5.3 core_ready_trades

**Purpose:** Stores valid trade records prepared for CORE.

| Column | Type | Nullable | Description |
|---|---|---|---|
| trade_id | VARCHAR | YES | Trade identifier. |
| counterparty_id | VARCHAR | YES | Counterparty reference. |
| instrument_id | VARCHAR | YES | Instrument reference. |
| trade_date | DATE | YES | Trade date. |
| maturity_date | DATE | YES | Maturity date. |
| currency | VARCHAR | YES | Trade currency. |
| notional_amount | DOUBLE | YES | Notional amount. |
| trade_status | VARCHAR | YES | Trade status. |
| _source_file | VARCHAR | YES | Source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Load timestamp. |
| _batch_id | VARCHAR | YES | Source batch identifier. |

## 5.4 core_ready_market_prices

**Purpose:** Stores valid market price records prepared for CORE.

| Column | Type | Nullable | Description |
|---|---|---|---|
| price_id | VARCHAR | YES | Market price identifier. |
| instrument_id | VARCHAR | YES | Instrument reference. |
| price_date | DATE | YES | Price date. |
| market_price | DOUBLE | YES | Market price. |
| price_source | VARCHAR | YES | Price source. |
| _source_file | VARCHAR | YES | Source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Load timestamp. |
| _batch_id | VARCHAR | YES | Source batch identifier. |

## 5.5 core_ready_cashflows

**Purpose:** Stores valid cashflow records prepared for CORE.

| Column | Type | Nullable | Description |
|---|---|---|---|
| cashflow_id | VARCHAR | YES | Cashflow identifier. |
| trade_id | VARCHAR | YES | Related trade reference. |
| payment_date | DATE | YES | Payment date. |
| currency | VARCHAR | YES | Payment currency. |
| cashflow_amount | DOUBLE | YES | Cashflow amount. |
| cashflow_type | VARCHAR | YES | Cashflow classification. |
| payment_status | VARCHAR | YES | Payment status. |
| _source_file | VARCHAR | YES | Source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Load timestamp. |
| _batch_id | VARCHAR | YES | Source batch identifier. |

---

# 6. CORE Dimensional Model

CORE contains two dimensions and three fact tables.

## 6.1 dim_counterparty

**Purpose:** Counterparty dimension containing master and descriptive attributes.

**Logical identifier:** `counterparty_id`

| Column | Type | Nullable | Description |
|---|---|---|---|
| counterparty_id | VARCHAR | YES | Counterparty identifier. |
| counterparty_name | VARCHAR | YES | Counterparty name. |
| country | VARCHAR | YES | Country. |
| base_currency | VARCHAR | YES | Base currency. |
| risk_rating | VARCHAR | YES | Risk classification. |
| status | VARCHAR | YES | Counterparty status. |
| _source_file | VARCHAR | YES | Original source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Original load timestamp. |
| _batch_id | VARCHAR | YES | Original batch identifier. |
| _core_created_at | TIMESTAMP WITH TIME ZONE | YES | CORE creation timestamp. |
| _core_batch_id | VARCHAR | YES | CORE processing batch identifier. |

## 6.2 dim_instrument

**Purpose:** Financial instrument dimension containing descriptive attributes.

**Logical identifier:** `instrument_id`

| Column | Type | Nullable | Description |
|---|---|---|---|
| instrument_id | VARCHAR | YES | Instrument identifier. |
| instrument_type | VARCHAR | YES | Instrument classification. |
| description | VARCHAR | YES | Instrument description. |
| base_currency | VARCHAR | YES | Base currency. |
| status | VARCHAR | YES | Instrument status. |
| _source_file | VARCHAR | YES | Original source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Original load timestamp. |
| _batch_id | VARCHAR | YES | Original batch identifier. |
| _core_created_at | TIMESTAMP WITH TIME ZONE | YES | CORE creation timestamp. |
| _core_batch_id | VARCHAR | YES | CORE processing batch identifier. |

## 6.3 fact_trade

**Purpose:** Trade transaction fact containing financial measures and descriptive references.

**Logical identifier:** `trade_id`

| Column | Type | Nullable | Description |
|---|---|---|---|
| trade_id | VARCHAR | YES | Trade identifier. |
| counterparty_id | VARCHAR | YES | Counterparty reference. |
| instrument_id | VARCHAR | YES | Instrument reference. |
| trade_date | DATE | YES | Trade date. |
| maturity_date | DATE | YES | Maturity date. |
| currency | VARCHAR | YES | Trade currency. |
| notional_amount | DOUBLE | YES | Trade notional amount. |
| trade_status | VARCHAR | YES | Trade status. |
| counterparty_name | VARCHAR | YES | Counterparty descriptive attribute. |
| counterparty_country | VARCHAR | YES | Counterparty country. |
| counterparty_risk_rating | VARCHAR | YES | Counterparty risk classification. |
| instrument_type | VARCHAR | YES | Instrument classification. |
| instrument_description | VARCHAR | YES | Instrument description. |
| instrument_base_currency | VARCHAR | YES | Instrument base currency. |
| _source_file | VARCHAR | YES | Original source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Original load timestamp. |
| _batch_id | VARCHAR | YES | Original batch identifier. |
| _core_created_at | TIMESTAMP WITH TIME ZONE | YES | CORE creation timestamp. |
| _core_batch_id | VARCHAR | YES | CORE processing batch identifier. |

## 6.4 fact_market_price

**Purpose:** Market price fact containing instrument price observations.

**Logical identifier:** `price_id`

| Column | Type | Nullable | Description |
|---|---|---|---|
| price_id | VARCHAR | YES | Price observation identifier. |
| instrument_id | VARCHAR | YES | Instrument reference. |
| price_date | DATE | YES | Market price date. |
| market_price | DOUBLE | YES | Observed market price. |
| price_source | VARCHAR | YES | Market data source. |
| instrument_type | VARCHAR | YES | Instrument classification. |
| instrument_description | VARCHAR | YES | Instrument description. |
| base_currency | VARCHAR | YES | Instrument base currency. |
| _source_file | VARCHAR | YES | Original source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Original load timestamp. |
| _batch_id | VARCHAR | YES | Original batch identifier. |
| _core_created_at | TIMESTAMP WITH TIME ZONE | YES | CORE creation timestamp. |
| _core_batch_id | VARCHAR | YES | CORE processing batch identifier. |

## 6.5 fact_cashflow

**Purpose:** Cashflow fact containing payment information and associated trade attributes.

**Logical identifier:** `cashflow_id`

| Column | Type | Nullable | Description |
|---|---|---|---|
| cashflow_id | VARCHAR | YES | Cashflow identifier. |
| trade_id | VARCHAR | YES | Trade reference. |
| counterparty_id | VARCHAR | YES | Counterparty reference. |
| instrument_id | VARCHAR | YES | Instrument reference. |
| payment_date | DATE | YES | Payment date. |
| currency | VARCHAR | YES | Payment currency. |
| cashflow_amount | DOUBLE | YES | Cashflow amount. |
| cashflow_type | VARCHAR | YES | Cashflow classification. |
| payment_status | VARCHAR | YES | Payment status. |
| trade_date | DATE | YES | Related trade date. |
| maturity_date | DATE | YES | Related trade maturity date. |
| trade_status | VARCHAR | YES | Related trade status. |
| notional_amount | DOUBLE | YES | Related trade notional amount. |
| counterparty_name | VARCHAR | YES | Counterparty descriptive attribute. |
| instrument_type | VARCHAR | YES | Instrument classification. |
| _source_file | VARCHAR | YES | Original source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Original load timestamp. |
| _batch_id | VARCHAR | YES | Original batch identifier. |
| _core_created_at | TIMESTAMP WITH TIME ZONE | YES | CORE creation timestamp. |
| _core_batch_id | VARCHAR | YES | CORE processing batch identifier. |

---

# 7. QUARANTINE Layer

QUARANTINE stores rejected records and their rejection metadata.

## 7.1 quarantine_trades

**Purpose:** Stores rejected trade records.

| Column | Type | Nullable | Description |
|---|---|---|---|
| trade_id | VARCHAR | YES | Trade identifier. |
| counterparty_id | VARCHAR | YES | Counterparty reference. |
| instrument_id | VARCHAR | YES | Instrument reference. |
| trade_date | DATE | YES | Trade date. |
| maturity_date | DATE | YES | Maturity date. |
| currency | VARCHAR | YES | Trade currency. |
| notional_amount | DOUBLE | YES | Notional amount. |
| trade_status | VARCHAR | YES | Trade status. |
| _source_file | VARCHAR | YES | Source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Original load timestamp. |
| _batch_id | VARCHAR | YES | Source batch identifier. |
| rejection_reason | VARCHAR | YES | Reason for rejection. |
| quarantine_batch_id | VARCHAR | YES | Quarantine processing batch. |
| quarantined_at | TIMESTAMP WITH TIME ZONE | YES | Quarantine timestamp. |

## 7.2 quarantine_market_prices

**Purpose:** Stores rejected market price records.

| Column | Type | Nullable | Description |
|---|---|---|---|
| price_id | VARCHAR | YES | Price identifier. |
| instrument_id | VARCHAR | YES | Instrument reference. |
| price_date | DATE | YES | Price date. |
| market_price | DOUBLE | YES | Market price. |
| price_source | VARCHAR | YES | Price source. |
| _source_file | VARCHAR | YES | Source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Original load timestamp. |
| _batch_id | VARCHAR | YES | Source batch identifier. |
| rejection_reason | VARCHAR | YES | Reason for rejection. |
| quarantine_batch_id | VARCHAR | YES | Quarantine processing batch. |
| quarantined_at | TIMESTAMP WITH TIME ZONE | YES | Quarantine timestamp. |

## 7.3 quarantine_cashflows

**Purpose:** Stores rejected cashflow records.

| Column | Type | Nullable | Description |
|---|---|---|---|
| cashflow_id | VARCHAR | YES | Cashflow identifier. |
| trade_id | VARCHAR | YES | Trade reference. |
| payment_date | DATE | YES | Payment date. |
| currency | VARCHAR | YES | Payment currency. |
| cashflow_amount | DOUBLE | YES | Cashflow amount. |
| cashflow_type | VARCHAR | YES | Cashflow classification. |
| payment_status | VARCHAR | YES | Payment status. |
| _source_file | VARCHAR | YES | Source file. |
| _loaded_at | TIMESTAMP WITH TIME ZONE | YES | Original load timestamp. |
| _batch_id | VARCHAR | YES | Source batch identifier. |
| rejection_reason | VARCHAR | YES | Reason for rejection. |
| quarantine_batch_id | VARCHAR | YES | Quarantine processing batch. |
| quarantined_at | TIMESTAMP WITH TIME ZONE | YES | Quarantine timestamp. |

## 7.4 quarantine_execution_audit

**Purpose:** Stores historical quarantine execution audit information.

| Column | Type | Nullable | Description |
|---|---|---|---|
| execution_id | VARCHAR | YES | Execution identifier. |
| batch_id | VARCHAR | YES | Batch identifier. |
| total_source | BIGINT | YES | Source record count. |
| total_valid | BIGINT | YES | Valid record count. |
| total_rejected | BIGINT | YES | Rejected record count. |
| execution_status | VARCHAR | YES | Execution status. |
| executed_at | TIMESTAMP | YES | Execution timestamp. |

---

# 8. Data Quality Table

## 8.1 data_quality_results

**Purpose:** Stores data quality validation outcomes.

| Column | Type | Nullable | Description |
|---|---|---|---|
| validation_id | VARCHAR | YES | Validation execution identifier. |
| batch_id | VARCHAR | YES | Associated batch identifier. |
| rule_name | VARCHAR | YES | Validation rule name. |
| source_table | VARCHAR | YES | Source table evaluated. |
| records_checked | BIGINT | YES | Number of records checked. |
| failed_records | BIGINT | YES | Number of failed records. |
| validation_status | VARCHAR | YES | Validation result status. |
| executed_at | TIMESTAMP | YES | Validation timestamp. |
| details | VARCHAR | YES | Additional validation information. |

---

# 9. Centralized Audit Tables

These tables support centralized monitoring and execution traceability.

Unlike most business tables, the centralized audit tables contain NOT NULL columns. Their nullability is documented exactly as returned by the DuckDB catalog.

## 9.1 etl_execution_audit

**Purpose:** Stores pipeline execution metadata.

| Column | Type | Nullable | Description |
|---|---|---|---|
| execution_id | VARCHAR | NO | Execution identifier. |
| pipeline_name | VARCHAR | NO | Pipeline name. |
| stage_name | VARCHAR | NO | Processing stage. |
| batch_id | VARCHAR | YES | Associated batch. |
| parent_execution_id | VARCHAR | YES | Parent execution identifier. |
| execution_status | VARCHAR | NO | Execution status. |
| started_at | TIMESTAMP | NO | Execution start timestamp. |
| finished_at | TIMESTAMP | YES | Execution end timestamp. |
| duration_seconds | DOUBLE | YES | Execution duration in seconds. |
| error_message | VARCHAR | YES | Execution error details. |

## 9.2 etl_execution_metrics

**Purpose:** Stores quantitative execution and validation metrics.

| Column | Type | Nullable | Description |
|---|---|---|---|
| metric_id | VARCHAR | NO | Metric record identifier. |
| execution_id | VARCHAR | NO | Associated execution. |
| metric_name | VARCHAR | NO | Metric name. |
| metric_value | DOUBLE | YES | Metric value. |
| entity_name | VARCHAR | YES | Associated entity, when applicable. |
| details | VARCHAR | YES | Additional metric information. |
| recorded_at | TIMESTAMP | NO | Metric recording timestamp. |

## 9.3 etl_execution_logs

**Purpose:** Stores execution events and operational messages.

| Column | Type | Nullable | Description |
|---|---|---|---|
| log_id | VARCHAR | NO | Log record identifier. |
| execution_id | VARCHAR | NO | Associated execution. |
| log_level | VARCHAR | NO | Log severity. |
| event_type | VARCHAR | NO | Event classification. |
| message | VARCHAR | NO | Event message. |
| created_at | TIMESTAMP | NO | Event timestamp. |

## 9.4 etl_execution_lineage

**Purpose:** Stores parent-child execution dependencies.

| Column | Type | Nullable | Description |
|---|---|---|---|
| lineage_id | VARCHAR | NO | Lineage record identifier. |
| parent_execution_id | VARCHAR | NO | Parent execution. |
| child_execution_id | VARCHAR | NO | Child execution. |
| relationship_type | VARCHAR | NO | Relationship classification. |
| created_at | TIMESTAMP | NO | Lineage creation timestamp. |

---

# 10. Legacy and Supporting Audit Tables

These structures are present in the database and are documented separately from the current centralized audit framework.

## 10.1 etl_load_audit

**Purpose:** Stores historical or supporting file-load audit information.

| Column | Type | Nullable | Description |
|---|---|---|---|
| audit_id | VARCHAR | YES | Audit record identifier. |
| batch_id | VARCHAR | YES | Batch identifier. |
| source_file | VARCHAR | YES | Source file. |
| target_table | VARCHAR | YES | Destination table. |
| records_loaded | BIGINT | YES | Number of records loaded. |
| execution_status | VARCHAR | YES | Load execution status. |
| loaded_at | TIMESTAMP | YES | Load timestamp. |
| error_message | VARCHAR | YES | Error information. |

## 10.2 core_execution_audit

**Purpose:** Stores historical CORE execution audit information.

| Column | Type | Nullable | Description |
|---|---|---|---|
| execution_id | VARCHAR | YES | Execution identifier. |
| batch_id | VARCHAR | YES | Batch identifier. |
| total_source | BIGINT | YES | Source record count. |
| total_core | BIGINT | YES | CORE record count. |
| execution_status | VARCHAR | YES | Execution status. |
| executed_at | TIMESTAMP | YES | Execution timestamp. |

---

# 11. Logical Relationships

The following logical relationships describe the principal business references in the data model.

| Parent table | Parent identifier | Child table | Child reference |
|---|---|---|---|
| dim_counterparty | counterparty_id | fact_trade | counterparty_id |
| dim_instrument | instrument_id | fact_trade | instrument_id |
| dim_instrument | instrument_id | fact_market_price | instrument_id |
| fact_trade | trade_id | fact_cashflow | trade_id |

These relationships are validated through the pipeline's referential integrity checks.

They represent logical data relationships and should not be interpreted as proof of enforced database foreign key constraints.

---

# 12. Current Batch Data Profile

**Baseline Batch ID:** `42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3`

| Metric | Value |
|---|---:|
| Source records | 535 |
| Valid records | 527 |
| Rejected records | 8 |
| CORE counterparties | 15 |
| CORE instruments | 10 |
| CORE trades | 97 |
| CORE market prices | 309 |
| CORE cashflows | 96 |
| Reporting views | 5 |
| Reporting validation rules | 32 |
| Reporting validation failures | 0 |

### 12.1 Unified lineage test

**Test Batch ID:** `11111111-1111-4111-8111-111111111111`

The isolated lineage test validated the six-stage processing chain:

1. GENERATE_DATA
2. STAGING
3. STAGING_DATA_QUALITY
4. QUARANTINE
5. CORE
6. REPORTING

All six executions completed with SUCCESS.

The test used an isolated database and source directory. Its execution results are separate from the original baseline batch.

---

# 13. Data Dictionary Scope and Limitations

This dictionary documents the 26 physical base tables returned by the DuckDB catalog inspection.

It does not claim to document:

- Physical primary key constraints not confirmed by the inspection.
- Physical foreign key constraints not confirmed by the inspection.
- Indexes or performance statistics.
- View column definitions.
- Business rules beyond those established in the implemented pipeline.

The NULLABLE column records the catalog-reported nullability. A logical identifier does not automatically imply a physical NOT NULL or primary key constraint.

Reporting views are documented separately in the architecture and reporting documentation.

---

## 14. Document Status

**Status:** Updated data dictionary based on the verified DuckDB physical schema.

**Database:** `etl_elt.duckdb`

**Database version inspected:** DuckDB 2.0.2.

**Physical tables:** 26.

**Centralized audit tables:** 4.

**Legacy audit tables:** 3.

**Baseline batch:** `42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3`

**Unified lineage test batch:** `11111111-1111-4111-8111-111111111111`

**Document:** `data_dictionary.md`
