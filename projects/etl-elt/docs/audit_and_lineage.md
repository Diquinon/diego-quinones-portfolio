
# Centralized Audit and Data Lineage
## ETL / ELT Technical Documentation

**Project:** Data Engineering Portfolio  
**Author:** Diego Quiñones  
**Database:** DuckDB  
**Audit manager:** `projects/etl-elt/scripts/common/audit_manager.py`  
**Pipeline:** `ETL_PORTFOLIO`  
**Status:** Implemented and validated locally

---

## 1. Purpose

This document describes the centralized execution auditing and data lineage framework implemented in the ETL / ELT pipeline.

The framework provides operational traceability across the pipeline stages by recording:

- Execution identifiers.
- Pipeline and stage names.
- Batch identifiers.
- Parent-child execution dependencies.
- Execution status and duration.
- Quantitative execution metrics.
- Operational events and messages.

The objective is to provide a centralized mechanism for monitoring, traceability, reconciliation, and execution history.

The framework supports batch-level tracking from source data generation through the analytical reporting layer.

---

## 2. Audit Architecture

The centralized audit manager is implemented in:

`projects/etl-elt/scripts/common/audit_manager.py`

It provides reusable functions integrated into the pipeline stages.

```text
                 ETL / ELT PIPELINE
                         |
         +---------------+---------------+
         |               |               |
         v               v               v
    EXECUTION         METRICS          EVENTS
      AUDIT          REGISTRY          LOGS
         |               |               |
         +---------------+---------------+
                         |
                         v
                  CENTRALIZED AUDIT
                         |
                         v
                  EXECUTION LINEAGE
```

The framework uses four centralized database tables:

| Table | Responsibility |
|---|---|
| `etl_execution_audit` | Execution metadata and status |
| `etl_execution_metrics` | Quantitative execution measurements |
| `etl_execution_logs` | Operational events and messages |
| `etl_execution_lineage` | Parent-child execution dependencies |

These tables provide the audit foundation for the processing pipeline.

---

## 3. Execution Audit Table

### 3.1 etl_execution_audit

**Purpose:** Stores one execution header for each registered pipeline stage execution.

| Column | Data type | Description |
|---|---|---|
| execution_id | VARCHAR | Unique execution identifier |
| pipeline_name | VARCHAR | Name of the pipeline |
| stage_name | VARCHAR | Name of the executed stage |
| batch_id | VARCHAR | Associated processing batch |
| parent_execution_id | VARCHAR | Parent execution identifier, when applicable |
| execution_status | VARCHAR | Current execution status |
| started_at | TIMESTAMP | Execution start timestamp |
| finished_at | TIMESTAMP | Execution completion timestamp |
| duration_seconds | DOUBLE | Total execution duration |
| error_message | VARCHAR | Error description when execution fails |

### 3.2 Execution statuses

The audit manager defines the following execution statuses:

| Status | Meaning |
|---|---|
| RUNNING | Execution has started and has not been finalized |
| SUCCESS | Execution completed successfully |
| FAILED | Execution terminated with an error |

The finalization function accepts SUCCESS or FAILED.

A successful execution status describes the execution process, not necessarily the absence of data quality findings.

For example, a Data Quality execution may finish successfully while recording failed validation rules. The execution completed correctly even though it identified records requiring quarantine.

---

## 4. Execution Metrics

### 4.1 etl_execution_metrics

**Purpose:** Stores quantitative metrics associated with an execution.

| Column | Data type | Description |
|---|---|---|
| metric_id | VARCHAR | Unique metric record identifier |
| execution_id | VARCHAR | Associated execution |
| metric_name | VARCHAR | Name of the metric |
| metric_value | DOUBLE | Numeric metric value |
| entity_name | VARCHAR | Related entity, when applicable |
| details | VARCHAR | Additional metric information |
| recorded_at | TIMESTAMP | Metric recording timestamp |

Metrics provide a quantitative view of pipeline execution.

Examples include:

- Records loaded.
- Records read.
- Records accepted.
- Records rejected.
- Number of validation rules.
- Number of passed rules.
- Number of failed rules.
- Number of orphan records.
- Reporting view record counts.
- Reconciliation results.

Metrics are stored separately from execution headers, allowing multiple metrics to be associated with a single execution.

### 4.2 Verified metric counts

The original baseline batch contained the following metric records:

| Stage | Metric records |
|---|---:|
| STAGING | 12 |
| STAGING_DATA_QUALITY | 22 |
| QUARANTINE | 18 |
| CORE | 14 |
| REPORTING | 41 |
| **Total** | **107** |

The unified lineage test batch registered 119 metric records across its six executions.

These values represent persisted metric records, not distinct business KPIs.

---

## 5. Operational Logs

### 5.1 etl_execution_logs

**Purpose:** Stores operational events associated with pipeline executions.

| Column | Data type | Description |
|---|---|---|
| log_id | VARCHAR | Unique log record identifier |
| execution_id | VARCHAR | Associated execution |
| log_level | VARCHAR | Event severity |
| event_type | VARCHAR | Event classification |
| message | VARCHAR | Event description |
| created_at | TIMESTAMP | Event creation timestamp |

### 5.2 Supported log levels

| Level | Meaning |
|---|---|
| INFO | Informational event |
| WARNING | Warning event |
| ERROR | Error event |

The audit manager validates log levels before persisting events.

Examples of registered events include:

- `STAGING_LOAD_STARTED`
- `STAGING_LOAD_COMPLETED`
- `EXECUTION_STARTED`
- `DATA_QUALITY_SUMMARY`
- `QUARANTINE_SUMMARY`
- `CORE_RECONCILIATION`
- `REPORTING_STARTED`
- `REPORTING_VALIDATION_COMPLETED`
- `EXECUTION_FINISHED`

### 5.3 Operational log validation

The unified lineage test batch registered 18 operational log records.

These records provide execution-level traceability for the six registered stages.

The detailed log inventory can be inspected using the `etl_execution_logs` table.

---

## 6. Execution Lineage

### 6.1 etl_execution_lineage

**Purpose:** Records dependencies between pipeline stage executions.

| Column | Data type | Description |
|---|---|---|
| lineage_id | VARCHAR | Unique lineage record identifier |
| parent_execution_id | VARCHAR | Parent execution identifier |
| child_execution_id | VARCHAR | Dependent execution identifier |
| relationship_type | VARCHAR | Dependency classification |
| created_at | TIMESTAMP | Lineage creation timestamp |

The current implementation registers the relationship type:

`STAGE_DEPENDENCY`

### 6.2 Unified pipeline execution dependency

The unified lineage test validated six execution stages connected by five lineage relationships.

```text
GENERATE_DATA
      |
      | STAGE_DEPENDENCY
      v
   STAGING
      |
      | STAGE_DEPENDENCY
      v
STAGING_DATA_QUALITY
      |
      | STAGE_DEPENDENCY
      v
 QUARANTINE
      |
      | STAGE_DEPENDENCY
      v
    CORE
      |
      | STAGE_DEPENDENCY
      v
  REPORTING
```

Each child execution stores its parent execution identifier.

This allows the pipeline execution history to be reconstructed using the centralized audit tables.

### 6.3 Parent-child relationships

The unified lineage test registered the following relationships:

| Parent stage | Child stage | Relationship |
|---|---|---|
| GENERATE_DATA | STAGING | STAGE_DEPENDENCY |
| STAGING | STAGING_DATA_QUALITY | STAGE_DEPENDENCY |
| STAGING_DATA_QUALITY | QUARANTINE | STAGE_DEPENDENCY |
| QUARANTINE | CORE | STAGE_DEPENDENCY |
| CORE | REPORTING | STAGE_DEPENDENCY |

The test confirmed five lineage relationships for the six execution stages.

---

## 7. Audit Manager Functions

The audit manager exposes reusable functions for pipeline integration.

| Function | Responsibility |
|---|---|
| `utc_now()` | Generates a UTC timestamp without timezone metadata |
| `create_audit_tables()` | Creates the four centralized audit tables if they do not exist |
| `start_execution()` | Registers a new execution with RUNNING status |
| `record_metric()` | Persists an execution metric |
| `log_event()` | Persists an operational event |
| `finish_execution()` | Finalizes an execution and calculates its duration |
| `get_execution_summary()` | Retrieves execution information and metrics |

### 7.1 Execution lifecycle

The standard execution lifecycle is:

1. Initialize the audit tables.
2. Register the execution.
3. Record the parent execution when applicable.
4. Log the execution start.
5. Execute the business transformation or validation.
6. Persist execution metrics.
7. Finalize the execution as SUCCESS or FAILED.
8. Persist the final execution event.

### 7.2 Duration calculation

The audit manager calculates duration using:

`finished_at - started_at`

The result is stored in seconds in `duration_seconds`.

### 7.3 Error handling

When an execution fails, the manager can record:

- FAILED status.
- Error message.
- ERROR-level event.
- Completion timestamp.
- Execution duration.

This preserves operational information about unsuccessful executions.

---

## 8. Batch ID Management

The pipeline uses a common Batch ID to associate source data and downstream processing stages.

The generator supports the following Batch ID resolution precedence:

1. Explicit Batch ID passed to the function.
2. `ETL_BATCH_ID` environment variable.
3. New UUID when neither is provided by the generator.

Downstream stages require the existing batch identifier and associate their execution with the appropriate parent execution.

This prevents downstream stages from generating unrelated batch identifiers.

### 8.1 Batch-level traceability

A common Batch ID supports:

- Batch-level reconciliation.
- Execution traceability.
- Parent-child lineage.
- Consistent audit queries.
- Controlled test execution.
- Separation between isolated tests and production data.

The Batch ID is stored in the central execution audit table.

---

## 9. Transaction and Audit Separation

The pipeline integration separates business processing transactions from centralized audit persistence.

The general approach is:

```text
INITIALIZE AUDIT
       |
       v
START EXECUTION
       |
       v
BEGIN BUSINESS TRANSACTION
       |
       v
EXECUTE PROCESSING
       |
       +---------------------+
       |                     |
       v                     v
    SUCCESS                FAILURE
       |                     |
       v                     v
 COMMIT TRANSACTION     ROLLBACK TRANSACTION
       |                     |
       v                     v
 PERSIST METRICS        RECORD FAILURE
       |                     |
       v                     v
 FINISH SUCCESS         FINISH FAILED
```

The exact transaction flow is implemented in the individual stage scripts.

The objective is to avoid treating a successful audit write as proof that business data transformations succeeded, or vice versa.

---

## 10. Verified Execution Results

The project contains separate baseline and isolated test executions.

These batches must be treated as different execution contexts.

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

All five executions finished with SUCCESS.

This batch contains four registered stage dependencies.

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

All six executions finished with SUCCESS.

The test registered:

| Audit component | Result |
|---|---:|
| Execution audit records | 6 |
| Execution metric records | 119 |
| Operational log records | 18 |
| Lineage relationships | 5 |
| Successful executions | 6 |
| Failed executions | 0 |

The six execution records shared the same Batch ID and formed a complete parent-child chain.

### 10.3 Reporting validation metrics

The REPORTING execution registered:

| Metric | Value |
|---|---:|
| `validation_rules_total` | 32 |
| `validation_rules_passed` | 32 |
| `validation_rules_failed` | 0 |
| `validation_rules_errors` | 0 |

It also registered record counts for all five reporting views.

---

## 11. Audit Architecture Benefits

The centralized audit framework provides:

- Consistent execution registration.
- Batch-level traceability.
- Parent-child dependency tracking.
- Execution status monitoring.
- Duration measurements.
- Centralized metric storage.
- Operational event history.
- Error recording.
- Historical execution inspection.
- A foundation for pipeline monitoring and future dashboards.

The framework reduces the need for each processing stage to implement its own independent execution audit structure.

It also enables downstream consumers and operational users to reconstruct the processing history for a given Batch ID.

---

## 12. Technical Scope and Limitations

The current audit manager implements execution headers, metrics, logs, and lineage.

The implementation does not independently provide:

- Automatic retry orchestration.
- Scheduling or workflow orchestration.
- A monitoring dashboard.
- Automatic alert delivery.
- A complete dependency graph visualization.
- Database-enforced foreign keys for audit references.
- Automatic recovery of interrupted RUNNING executions.

These capabilities can be considered future enhancements rather than existing implemented features.

The audit framework is currently implemented locally using DuckDB.

No external monitoring platform or cloud-based audit service is deployed.

---

## 13. Document Status

**Status:** Updated technical documentation based on the implemented audit manager, original baseline batch, and verified unified lineage test.

**Audit implementation:** `projects/etl-elt/scripts/common/audit_manager.py`

**Database:** `etl_elt.duckdb`

**Baseline batch:** `42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3`

**Unified lineage test batch:** `11111111-1111-4111-8111-111111111111`

**Document:** `audit_and_lineage.md`
