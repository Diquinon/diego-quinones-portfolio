
-- 04_control_queries.sql
-- Run after schema, seed data and reporting views.
-- Core tables are explicitly referenced using the CORE schema.
-- Reporting views are created in the MAIN schema.

-- ============================================================
-- A. ROW COUNTS BY ENTITY
-- ============================================================

SELECT
    'trades' AS entity,
    COUNT(*) AS row_count
FROM core.fact_trade

UNION ALL

SELECT
    'counterparties',
    COUNT(*)
FROM core.dim_counterparty

UNION ALL

SELECT
    'instruments',
    COUNT(*)
FROM core.dim_instrument

UNION ALL

SELECT
    'market_prices',
    COUNT(*)
FROM core.fact_market_price

UNION ALL

SELECT
    'cashflows',
    COUNT(*)
FROM core.fact_cashflow;


-- ============================================================
-- B. PRIMARY / UNIQUE BUSINESS KEY CHECK
-- Expected result: zero rows
-- ============================================================

SELECT
    source_trade_ref,
    COUNT(*) AS duplicate_count

FROM core.fact_trade

GROUP BY source_trade_ref

HAVING COUNT(*) > 1;


-- ============================================================
-- C. REFERENTIAL INTEGRITY CHECK
-- Expected result: zero rows
-- ============================================================

SELECT
    t.trade_id

FROM core.fact_trade t

LEFT JOIN core.dim_counterparty cp
    ON cp.counterparty_id = t.counterparty_id

LEFT JOIN core.dim_instrument i
    ON i.instrument_id = t.instrument_id

WHERE
    cp.counterparty_id IS NULL
    OR i.instrument_id IS NULL;


-- ============================================================
-- D. CASHFLOW RECONCILIATION EXCEPTIONS
-- ============================================================

SELECT *

FROM main.vw_cashflow_reconciliation

WHERE reconciliation_result <> 'MATCHED'

ORDER BY
    due_date,
    trade_id;


-- ============================================================
-- E. DATA QUALITY REGISTER
-- ============================================================

SELECT
    exception_type,
    COUNT(*) AS exception_count

FROM main.vw_data_quality_exceptions

GROUP BY exception_type

ORDER BY exception_type;


-- ============================================================
-- F. ACTIVE TRADES WITHOUT MARKET PRICE
-- ============================================================

SELECT
    trade_id,
    instrument_name,
    trade_status,
    price_date

FROM main.vw_trade_enriched

WHERE
    trade_status = 'ACTIVE'
    AND price_factor IS NULL;
