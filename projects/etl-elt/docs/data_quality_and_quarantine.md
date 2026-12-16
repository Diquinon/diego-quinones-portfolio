
# Data Quality and Quarantine Framework
## ETL / ELT Technical Documentation

**Project:** Data Engineering Portfolio  
**Author:** Diego Quiñones  
**Database:** DuckDB  
**Validation engine:** Python + SQL  
**Baseline Batch ID:** `42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3`  
**Unified lineage test batch:** `11111111-1111-4111-8111-111111111111`

---

## 1. Purpose

This document describes the data quality validation and quarantine mechanisms implemented in the ETL / ELT pipeline.

The framework evaluates source data before it enters the CORE layer, identifies records that do not comply with validation rules, and separates valid and rejected records.

The main objectives are:

- Validate source record volumes.
- Detect duplicate business identifiers.
- Verify referential integrity.
- Apply financial business rules.
- Persist validation results.
- Isolate rejected records through quarantine.
- Maintain batch-level traceability.
- Register execution metrics and events in centralized audit.

---

## 2. Data Quality Architecture

The data quality process is executed after STAGING ingestion.

```text
                 SOURCE DATA
                      |
                      v
                   STAGING
                      |
                      v
            DATA QUALITY ENGINE
                      |
          +-----------+-----------+
          |                       |
          v                       v
      VALIDATION              VALIDATION
       PASSED                  FAILED
          |                       |
          |                       v
          |                   QUARANTINE
          |                       |
          |                       v
          |                REJECTED RECORDS
          |
          v
      CORE READY
          |
          v
         CORE
```

The validation engine evaluates the five STAGING entities.

The quarantine stage separates records that are not eligible for CORE processing.

The complete pipeline includes source generation, STAGING, Data Quality, Quarantine, CORE, and REPORTING.

---

## 3. Validation Engine

**Implementation file:**

`projects/etl-elt/scripts/transform/validate_staging.py`

The validation engine uses Python and DuckDB SQL queries.

Main processing functions:

| Function | Responsibility |
|---|---|
| `get_count()` | Retrieves the number of records in a table. |
| `get_staging_batch_id()` | Checks that all STAGING tables share one batch identifier. |
| `create_quality_table()` | Creates the persistent validation results table. |
| `execute_validation()` | Executes a rule and persists its result. |
| `run_validations()` | Executes the 18 validation rules. |
| `calculate_summary()` | Calculates validation totals. |
| `persist_audit_metrics()` | Persists validation metrics in centralized audit. |
| `main()` | Controls the validation execution and transaction. |

### 3.1 Validation result statuses

| Status | Meaning |
|---|---|
| PASS | No failed records were detected by the rule. |
| FAIL | One or more records failed the rule. |

A FAIL result is a data quality finding. It does not necessarily mean that the validation program itself failed.

The execution status is managed separately by the centralized audit manager.

---

## 4. Validation Rules

The implementation contains 18 validation rules distributed across four categories.

### 4.1 Expected source volumes

Five rules verify that each STAGING table contains the expected number of records.

| Rule | Table | Expected records |
|---|---|---:|
| `stg_counterparties_expected_volume` | stg_counterparties | 15 |
| `stg_instruments_expected_volume` | stg_instruments | 10 |
| `stg_trades_expected_volume` | stg_trades | 100 |
| `stg_market_prices_expected_volume` | stg_market_prices | 310 |
| `stg_cashflows_expected_volume` | stg_cashflows | 100 |

These checks detect unexpected differences between the generated source volumes and the loaded STAGING data.

### 4.2 Business identifier uniqueness

Five rules detect duplicate identifier values.

| Rule | Table | Identifier |
|---|---|---|
| `stg_counterparties_duplicate_keys` | stg_counterparties | counterparty_id |
| `stg_instruments_duplicate_keys` | stg_instruments | instrument_id |
| `stg_trades_duplicate_keys` | stg_trades | trade_id |
| `stg_market_prices_duplicate_keys` | stg_market_prices | price_id |
| `stg_cashflows_duplicate_keys` | stg_cashflows | cashflow_id |

The implementation groups records by their identifier and detects groups containing more than one record.

**Scope:** These rules validate duplicate values. They do not independently test whether identifiers are NULL.

### 4.3 Referential integrity

Four rules verify relationships between source entities.

| Rule | Source table | Reference table | Relationship |
|---|---|---|---|
| `trade_counterparty_reference` | stg_trades | stg_counterparties | counterparty_id |
| `trade_instrument_reference` | stg_trades | stg_instruments | instrument_id |
| `cashflow_trade_reference` | stg_cashflows | stg_trades | trade_id |
| `market_price_instrument_reference` | stg_market_prices | stg_instruments | instrument_id |

The validation queries use LEFT JOIN operations to identify records without a matching reference.

These checks help prevent inconsistent relationships from entering CORE.

### 4.4 Financial and business rules

Four rules evaluate financial values and trade dates.

| Rule | Table | Validation condition |
|---|---|---|
| `negative_trade_notional` | stg_trades | Trade notional must not be negative. |
| `negative_market_price` | stg_market_prices | Market price must not be negative. |
| `negative_cashflow_amount` | stg_cashflows | Cashflow amount must not be negative. |
| `invalid_trade_dates` | stg_trades | Trade and maturity dates must be valid; maturity cannot precede trade date. |

The queries use TRY_CAST for numeric and date validation.

This allows invalid values to be evaluated without immediately terminating the validation process due to a casting error.

---

## 5. Validation Results Persistence

The validation engine creates the following table:

`data_quality_results`

Its purpose is to preserve individual rule outcomes.

| Column | Type | Description |
|---|---|---|
| validation_id | VARCHAR | Unique validation result identifier. |
| batch_id | VARCHAR | Associated processing batch. |
| rule_name | VARCHAR | Executed validation rule. |
| source_table | VARCHAR | Table evaluated. |
| records_checked | BIGINT | Number of records evaluated. |
| failed_records | BIGINT | Number of records reported as failing. |
| validation_status | VARCHAR | PASS or FAIL. |
| executed_at | TIMESTAMP | Validation timestamp. |
| details | VARCHAR | Description of the validation. |

Each rule execution produces a persisted validation result.

The table provides historical evidence of data quality outcomes associated with a processing batch.

---

## 6. Quarantine Processing

**Implementation file:**

`projects/etl-elt/scripts/transform/build_quarantine.py`

The quarantine stage consumes the STAGING datasets and their validation findings.

Its purpose is to separate valid records from rejected records before CORE construction.

The process includes:

1. Identifying the STAGING batch.
2. Checking source batch consistency.
3. Reading the source entities.
4. Separating valid and rejected records.
5. Persisting rejected records in quarantine tables.
6. Preparing valid records in CORE READY tables.
7. Recording processing metrics in centralized audit.

### 6.1 Quarantine tables

| Table | Description |
|---|---|
| `quarantine_trades` | Rejected trade records. |
| `quarantine_market_prices` | Rejected market price records. |
| `quarantine_cashflows` | Rejected cashflow records. |

The physical database also contains `quarantine_execution_audit`, which belongs to the legacy audit structures.

Counterparties and instruments did not produce rejected records in the documented baseline batch.

### 6.2 CORE READY tables

| Table | Description |
|---|---|
| `core_ready_counterparties` | Valid counterparty records. |
| `core_ready_instruments` | Valid instrument records. |
| `core_ready_trades` | Valid trade records. |
| `core_ready_market_prices` | Valid market price records. |
| `core_ready_cashflows` | Valid cashflow records. |

These tables provide the validated input for the CORE construction stage.

---

## 7. Current Batch Quality Results

**Baseline Batch ID:**

`42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3`

### 7.1 STAGING validation summary

| Metric | Result |
|---|---:|
| Total validation rules | 18 |
| Passed rules | 12 |
| Failed rules | 6 |
| Failed records reported | 6 |

The six failed rules recorded in the current batch were:

| Rule | Failed records |
|---|---:|
| `cashflow_trade_reference` | 1 |
| `negative_cashflow_amount` | 1 |
| `negative_market_price` | 1 |
| `negative_trade_notional` | 1 |
| `trade_counterparty_reference` | 1 |
| `trade_instrument_reference` | 1 |

These failures are intentional data quality test cases included in the synthetic source data.

The other validation rules passed.

### 7.2 Quarantine summary

| Entity | Source records | Valid records | Rejected records |
|---|---:|---:|---:|
| Counterparties | 15 | 15 | 0 |
| Instruments | 10 | 10 | 0 |
| Trades | 100 | 97 | 3 |
| Market prices | 310 | 309 | 1 |
| Cashflows | 100 | 96 | 4 |
| **Total** | **535** | **527** | **8** |

### 7.3 Processing reconciliation

The quarantine process reconciled the source volume against valid and rejected records.

```text
SOURCE RECORDS:       535
VALID RECORDS:        527
REJECTED RECORDS:       8
                      -----
RECONCILIATION:       535
```

The reconciliation is:

`Source records = Valid records + Rejected records`

The current batch satisfies this condition:

`535 = 527 + 8`

### 7.4 Quality findings versus rejected records

The six failed validation rules and the eight quarantined records represent different measurements.

- Failed validation rules count rule outcomes.
- Failed records reported count findings recorded by the validation rules.
- Rejected records count the records excluded from CORE READY.
- A single rejected record may be associated with more than one quality finding.

Therefore, the number of failed rules or failed findings should not be interpreted as the total number of quarantined records.

---

## 8. Centralized Audit Integration

The validation and quarantine stages integrate with the centralized audit manager.

The audit framework records:

- Execution identifiers.
- Batch identifiers.
- Parent execution identifiers.
- Execution status.
- Validation metrics.
- Processing metrics.
- Operational events.
- Execution timestamps and duration.

### 8.1 STAGING Data Quality metrics

The current execution records:

| Metric | Value |
|---|---:|
| `validation_rules_total` | 18 |
| `validation_rules_passed` | 12 |
| `validation_rules_failed` | 6 |
| `validation_failed_records` | 6 |

Individual rule results are also registered as metrics.

### 8.2 QUARANTINE metrics

The current execution records:

| Metric | Value |
|---|---:|
| `records_read` | 535 |
| `records_valid` | 527 |
| `records_rejected` | 8 |

Entity-level metrics are also persisted.

### 8.3 Execution status interpretation

The STAGING Data Quality execution finished with status `SUCCESS`.

This means the validation process completed, persisted its findings, and registered its metrics successfully.

It does not mean all 18 data quality rules passed.

The six failed rules are expected findings from the synthetic test dataset and are handled by the quarantine process.

---

## 9. Unified Batch and Lineage Validation

An isolated test was executed to validate consistent Batch ID propagation across the complete pipeline.

**Unified test Batch ID:**

`11111111-1111-4111-8111-111111111111`

The test used an isolated source directory and DuckDB database.

### 9.1 Unified execution stages

| Stage | Execution ID | Status |
|---|---|---|
| GENERATE_DATA | `6d4c33b0-e711-44b8-9b62-891e25b2cddb` | SUCCESS |
| STAGING | `ac20e34d-cee2-4a01-902e-d6ba54ed4570` | SUCCESS |
| STAGING_DATA_QUALITY | `fff2fb46-9352-48e6-962a-355cad413349` | SUCCESS |
| QUARANTINE | `b74e659a-8ac2-4166-bf4a-fd345a418ca1` | SUCCESS |
| CORE | `4ca64fe6-9b12-47bd-b047-35e17d0d09c8` | SUCCESS |
| REPORTING | `da875721-4ffc-457d-8805-25f9dbccb6fd` | SUCCESS |

All six executions shared the same Batch ID.

The test confirmed five parent-child dependency relationships.

### 9.2 Data quality and quarantine outcomes

The isolated test reproduced the documented source data quality outcomes:

| Metric | Result |
|---|---:|
| Source records | 535 |
| Validation rules | 18 |
| Passed rules | 12 |
| Failed rules | 6 |
| Failed records reported | 6 |
| Valid records | 527 |
| Rejected records | 8 |

The unified test confirmed that the quality and quarantine stages operate within the same Batch ID lineage.

The original baseline batch and isolated test batch remain separate execution contexts.

---

## 10. Data Quality Controls and Limitations

The current implementation provides:

- Source volume validation.
- Duplicate identifier detection.
- Referential integrity validation.
- Financial amount checks.
- Trade date consistency checks.
- Persistent rule results.
- Batch-level traceability.
- Centralized audit metrics.
- Quarantine isolation.
- Source-to-output reconciliation.

The following distinctions are important:

- Duplicate checks do not independently validate NULL identifiers.
- The current validation engine does not include a separate rule for every possible business constraint.
- The quarantine output is documented using the observed batch results.
- The validation engine and the quarantine stage have separate execution responsibilities.
- A successful execution status is different from an all-rules-PASS data quality outcome.
- Failed validation rule counts are not equivalent to rejected record counts.

---

## 11. Final Results

The documented batch demonstrates that the quality and quarantine framework can identify invalid synthetic financial records and prevent them from entering CORE.

Key results:

- 535 source records evaluated.
- 18 STAGING validation rules executed.
- 12 validation rules passed.
- 6 failed rules detected intentionally.
- 527 valid records prepared for CORE.
- 8 rejected records isolated in quarantine.
- Source-to-quarantine reconciliation completed.
- Centralized execution metrics and logs persisted.
- Unified Batch ID propagation validated across six stages.

The downstream CORE layer subsequently loaded 527 records, with zero orphan trades and zero orphan cashflows.

---

## 12. Document Status

**Status:** Updated technical documentation based on the implemented validation code, observed baseline batch results, and isolated unified lineage test.

**Validation implementation:** `projects/etl-elt/scripts/transform/validate_staging.py`

**Quarantine implementation:** `projects/etl-elt/scripts/transform/build_quarantine.py`

**Audit implementation:** `projects/etl-elt/scripts/common/audit_manager.py`

**Database:** `etl_elt.duckdb`

**Baseline batch:** `42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3`

**Unified lineage test batch:** `11111111-1111-4111-8111-111111111111`

**Document:** `data_quality_and_quarantine.md`
