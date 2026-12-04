
-- ============================================================
-- 05_business_reports.sql
-- MUREX DATAMART - BUSINESS REPORTING LAYER
-- DuckDB
-- ============================================================


-- ============================================================
-- 1. TRADE BLOTTER
-- Detailed view of trading operations
-- ============================================================

SELECT
    trade_id,
    trade_date,
    value_date,
    book_code,
    counterparty_name,
    product_type,
    instrument_name,
    buy_sell,
    notional,
    currency,
    trade_status,
    signed_notional,
    illustrative_market_value

FROM main.vw_trade_enriched

ORDER BY
    trade_date,
    book_code,
    trade_id;


-- ============================================================
-- 2. DAILY POSITION SUMMARY
-- Aggregated positions by date, book, product and currency
-- ============================================================

SELECT
    trade_date,
    book_code,
    product_type,
    currency,

    COUNT(*) AS total_trades,

    SUM(signed_notional) AS net_position,

    SUM(illustrative_market_value) AS total_market_value

FROM main.vw_trade_enriched

WHERE trade_status = 'ACTIVE'

GROUP BY
    trade_date,
    book_code,
    product_type,
    currency

ORDER BY
    trade_date,
    book_code,
    product_type,
    currency;


-- ============================================================
-- 3. CASHFLOW SETTLEMENT STATUS
-- Monitoring of expected vs settled cashflows
-- ============================================================

SELECT
    cf.due_date,
    cf.currency,
    cf.settlement_status,

    COUNT(*) AS cashflow_count,

    SUM(cf.expected_amount) AS expected_total,

    SUM(COALESCE(cf.settled_amount, 0)) AS settled_total,

    SUM(cf.variance) AS total_variance

FROM core.vw_cashflow_reconciliation cf

GROUP BY
    cf.due_date,
    cf.currency,
    cf.settlement_status

ORDER BY
    cf.due_date,
    cf.currency,
    cf.settlement_status;


-- ============================================================
-- 4. COUNTERPARTY EXPOSURE
-- Illustrative market value concentration by currency
-- Not regulatory exposure
-- ============================================================

CREATE OR REPLACE VIEW main.vw_counterparty_exposure AS

WITH counterparty_totals AS (

    SELECT
        counterparty_name,
        counterparty_country,
        currency,

        COUNT(*) AS active_trades,

        SUM(signed_notional) AS net_signed_notional,

        SUM(
            COALESCE(illustrative_market_value, 0)
        ) AS illustrative_market_value

    FROM main.vw_trade_enriched

    WHERE trade_status = 'ACTIVE'

    GROUP BY
        counterparty_name,
        counterparty_country,
        currency
),

exposure_totals AS (

    SELECT
        *,

        SUM(
            ABS(illustrative_market_value)
        ) OVER (
            PARTITION BY currency
        ) AS currency_total_absolute_exposure

    FROM counterparty_totals
)

SELECT
    counterparty_name,
    counterparty_country,
    currency,
    active_trades,
    net_signed_notional,
    illustrative_market_value,

    CASE
        WHEN currency_total_absolute_exposure = 0
            THEN 0

        ELSE ROUND(
            ABS(illustrative_market_value)
            / currency_total_absolute_exposure * 100,
            2
        )
    END AS exposure_concentration_pct

FROM exposure_totals;


-- ============================================================
-- 4.1 COUNTERPARTY EXPOSURE REPORT
-- ============================================================

SELECT
    counterparty_name,
    counterparty_country,
    currency,
    active_trades,
    net_signed_notional,
    illustrative_market_value,
    exposure_concentration_pct

FROM main.vw_counterparty_exposure

ORDER BY
    currency,
    exposure_concentration_pct DESC,
    counterparty_name;


-- ============================================================
-- 5. DATA QUALITY EXCEPTIONS
-- Operational data quality monitoring
-- ============================================================

SELECT
    exception_type,
    business_key,
    exception_detail

FROM main.vw_data_quality_exceptions

ORDER BY
    exception_type,
    business_key;
