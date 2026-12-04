
-- 03_reporting_views.sql
-- Simplified illustrative reporting logic.
-- Core source tables use the CORE schema.

-- ============================================================
-- 1. ENRICHED TRADES
-- ============================================================

CREATE OR REPLACE VIEW main.vw_trade_enriched AS

SELECT
    t.trade_id,
    t.source_trade_ref,
    t.trade_date,
    t.value_date,
    t.book_code,
    cp.counterparty_name,
    cp.country_code AS counterparty_country,
    i.product_type,
    i.instrument_name,
    t.buy_sell,
    t.notional,
    t.currency,

    CASE
        WHEN t.buy_sell = 'BUY' THEN t.notional
        ELSE -t.notional
    END AS signed_notional,

    t.trade_status,
    p.price_date,

    -- Core column market_price exposed as price_factor
    p.market_price AS price_factor,

    CASE
        WHEN p.market_price IS NULL THEN NULL
        ELSE ROUND(
            (
                CASE
                    WHEN t.buy_sell = 'BUY' THEN t.notional
                    ELSE -t.notional
                END
            ) * p.market_price,
            2
        )
    END AS illustrative_market_value

FROM core.fact_trade t

JOIN core.dim_counterparty cp
    ON cp.counterparty_id = t.counterparty_id

JOIN core.dim_instrument i
    ON i.instrument_id = t.instrument_id

LEFT JOIN core.fact_market_price p
    ON p.instrument_id = t.instrument_id
    AND p.price_date = (
        SELECT MAX(p2.price_date)
        FROM core.fact_market_price p2
        WHERE p2.instrument_id = t.instrument_id
    );


-- ============================================================
-- 2. DAILY POSITIONS
-- ============================================================

CREATE OR REPLACE VIEW main.vw_daily_position AS

SELECT
    trade_date,
    book_code,
    product_type,
    currency,

    COUNT(*) FILTER (
        WHERE trade_status = 'ACTIVE'
    ) AS active_trade_count,

    SUM(signed_notional) FILTER (
        WHERE trade_status = 'ACTIVE'
    ) AS net_signed_notional,

    SUM(illustrative_market_value) FILTER (
        WHERE trade_status = 'ACTIVE'
    ) AS illustrative_market_value

FROM main.vw_trade_enriched

GROUP BY
    trade_date,
    book_code,
    product_type,
    currency;


-- ============================================================
-- 3. CASHFLOW RECONCILIATION
-- ============================================================

CREATE OR REPLACE VIEW main.vw_cashflow_reconciliation AS

SELECT
    cf.cashflow_id,
    cf.trade_id,
    t.book_code,
    cf.due_date,
    cf.currency,
    cf.expected_amount,
    cf.settled_amount,

    COALESCE(cf.settled_amount, 0)
        - cf.expected_amount AS settlement_variance,

    cf.settlement_status,

    CASE
        WHEN cf.settlement_status = 'SETTLED'
         AND ABS(
             COALESCE(cf.settled_amount, 0)
             - cf.expected_amount
         ) <= 0.01
            THEN 'MATCHED'

        WHEN cf.settlement_status = 'EXPECTED'
            THEN 'PENDING'

        WHEN cf.settlement_status = 'PARTIAL'
            THEN 'PARTIAL / REVIEW'

        WHEN cf.settlement_status = 'FAILED'
            THEN 'FAILED / REVIEW'

        ELSE 'MISMATCH / REVIEW'
    END AS reconciliation_result

FROM core.fact_cashflow cf

JOIN core.fact_trade t
    ON t.trade_id = cf.trade_id;


-- ============================================================
-- 4. DATA QUALITY EXCEPTIONS
-- ============================================================

CREATE OR REPLACE VIEW main.vw_data_quality_exceptions AS

-- 4.1 Missing market prices

SELECT
    'MISSING_MARKET_PRICE' AS exception_type,
    t.trade_id AS business_key,

    'No market price found for instrument '
        || t.instrument_id AS exception_detail

FROM core.fact_trade t

LEFT JOIN core.fact_market_price p
    ON p.instrument_id = t.instrument_id
    AND p.price_date = (
        SELECT MAX(p2.price_date)
        FROM core.fact_market_price p2
        WHERE p2.instrument_id = t.instrument_id
    )

WHERE
    t.trade_status = 'ACTIVE'
    AND p.instrument_id IS NULL


UNION ALL


-- 4.2 Invalid value dates

SELECT
    'INVALID_VALUE_DATE',
    t.trade_id,
    'Value date is earlier than trade date'

FROM core.fact_trade t

WHERE t.value_date < t.trade_date


UNION ALL


-- 4.3 Nonzero settlement variance

SELECT
    'NONZERO_SETTLEMENT_VARIANCE',
    cf.cashflow_id,
    'Settlement differs from expected amount'

FROM core.fact_cashflow cf

WHERE
    cf.settled_amount IS NOT NULL
    AND ABS(
        cf.settled_amount - cf.expected_amount
    ) > 0.01


UNION ALL


-- 4.4 Cancelled trades with cashflows

SELECT
    'CANCELLED_TRADE_WITH_CASHFLOW',
    t.trade_id,
    'Cancelled trade has associated cashflow; review business treatment'

FROM core.fact_trade t

JOIN core.fact_cashflow cf
    ON cf.trade_id = t.trade_id

WHERE t.trade_status = 'CANCELLED';
