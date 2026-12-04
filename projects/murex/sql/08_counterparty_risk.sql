
-- ============================================================
-- 08_counterparty_risk.sql
-- MUREX DATAMART - COUNTERPARTY RISK ANALYSIS
-- DuckDB
-- ============================================================

-- 1. CREATE CORE SCHEMA

CREATE SCHEMA IF NOT EXISTS core;


-- ============================================================
-- 2. COUNTERPARTY RISK LIMITS
-- Initial TEST limits, maintained separately by currency
-- ============================================================

CREATE TABLE IF NOT EXISTS core.counterparty_risk_limits (

    counterparty_name VARCHAR NOT NULL,

    currency VARCHAR NOT NULL,

    approved_limit DECIMAL(20,2) NOT NULL
        CHECK (approved_limit > 0),

    warning_threshold_pct DECIMAL(5,2)
        NOT NULL DEFAULT 80.00,

    critical_threshold_pct DECIMAL(5,2)
        NOT NULL DEFAULT 100.00,

    effective_date DATE NOT NULL DEFAULT CURRENT_DATE,

    limit_source VARCHAR NOT NULL DEFAULT 'TEST',

    PRIMARY KEY (counterparty_name, currency)

);


-- ============================================================
-- 3. TEST DATA
-- These values are illustrative, not approved credit limits
-- ============================================================

DELETE FROM core.counterparty_risk_limits
WHERE limit_source = 'TEST';


INSERT INTO core.counterparty_risk_limits
(
    counterparty_name,
    currency,
    approved_limit,
    warning_threshold_pct,
    critical_threshold_pct,
    effective_date,
    limit_source
)

VALUES

    ('Rio Plata Energy', 'COP',
     550000000, 80, 100, CURRENT_DATE, 'TEST'),

    ('Rio Plata Energy', 'EUR',
     150000, 80, 100, CURRENT_DATE, 'TEST'),

    ('Northstar Capital Ltd', 'EUR',
     220000, 80, 100, CURRENT_DATE, 'TEST'),

    ('Pacific Treasury Group', 'USD',
     100000, 80, 100, CURRENT_DATE, 'TEST'),

    ('Pacific Treasury Group', 'COP',
     20000000, 80, 100, CURRENT_DATE, 'TEST'),

    ('Andes Commercial Bank', 'USD',
     400000, 80, 100, CURRENT_DATE, 'TEST');


-- ============================================================
-- 4. COUNTERPARTY RISK REPORTING VIEW
-- ============================================================

CREATE OR REPLACE VIEW core.vw_counterparty_risk AS

SELECT

    e.counterparty_name,

    e.counterparty_country,

    e.currency,

    e.active_trades,

    e.net_signed_notional,

    e.illustrative_market_value,

    e.gross_market_value AS exposure_amount,

    e.exposure_concentration_pct,

    l.approved_limit,

    l.warning_threshold_pct,

    l.critical_threshold_pct,

    l.effective_date,

    l.limit_source,

    ROUND(
        100.0 * e.gross_market_value /
        NULLIF(l.approved_limit, 0),
        2
    ) AS limit_utilization_pct,

    ROUND(
        l.approved_limit - e.gross_market_value,
        2
    ) AS available_limit,

    CASE

        WHEN l.approved_limit IS NULL
            THEN 'NO_LIMIT'

        WHEN 100.0 * e.gross_market_value /
             NULLIF(l.approved_limit, 0)
             >= l.critical_threshold_pct
            THEN 'CRITICAL'

        WHEN 100.0 * e.gross_market_value /
             NULLIF(l.approved_limit, 0)
             >= l.warning_threshold_pct
            THEN 'WARNING'

        ELSE 'NORMAL'

    END AS risk_status

FROM main.vw_counterparty_exposure e

LEFT JOIN core.counterparty_risk_limits l

    ON e.counterparty_name = l.counterparty_name
    AND e.currency = l.currency;


-- ============================================================
-- 5. VALIDATION QUERY
-- ============================================================

SELECT *

FROM core.vw_counterparty_risk

ORDER BY
    currency,
    limit_utilization_pct DESC;
