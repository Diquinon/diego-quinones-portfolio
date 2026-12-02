-- 03_reporting_views.sql
-- Simplified illustrative reporting logic; not a production valuation model.

CREATE OR REPLACE VIEW vw_trade_enriched AS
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
    CASE WHEN t.buy_sell = 'BUY' THEN t.notional ELSE -t.notional END AS signed_notional,
    t.trade_status,
    p.price_date,
    p.price_factor,
    CASE
      WHEN p.price_factor IS NULL THEN NULL
      ELSE ROUND((CASE WHEN t.buy_sell = 'BUY' THEN t.notional ELSE -t.notional END) * p.price_factor, 2)
    END AS illustrative_market_value
FROM fact_trade t
JOIN dim_counterparty cp ON cp.counterparty_id = t.counterparty_id
JOIN dim_instrument i ON i.instrument_id = t.instrument_id
LEFT JOIN fact_market_price p
  ON p.instrument_id = t.instrument_id
 AND p.price_date = (SELECT MAX(p2.price_date)
                     FROM fact_market_price p2
                     WHERE p2.instrument_id = t.instrument_id);

CREATE OR REPLACE VIEW vw_daily_position AS
SELECT
    trade_date,
    book_code,
    product_type,
    currency,
    COUNT(*) FILTER (WHERE trade_status = 'ACTIVE') AS active_trade_count,
    SUM(signed_notional) FILTER (WHERE trade_status = 'ACTIVE') AS net_signed_notional,
    SUM(illustrative_market_value) FILTER (WHERE trade_status = 'ACTIVE') AS illustrative_market_value
FROM vw_trade_enriched
GROUP BY trade_date, book_code, product_type, currency;

CREATE OR REPLACE VIEW vw_cashflow_reconciliation AS
SELECT
    cf.cashflow_id,
    cf.trade_id,
    t.book_code,
    cf.due_date,
    cf.currency,
    cf.expected_amount,
    cf.settled_amount,
    COALESCE(cf.settled_amount, 0) - cf.expected_amount AS settlement_variance,
    cf.settlement_status,
    CASE
      WHEN cf.settlement_status = 'SETTLED'
       AND ABS(COALESCE(cf.settled_amount,0) - cf.expected_amount) <= 0.01 THEN 'MATCHED'
      WHEN cf.settlement_status = 'EXPECTED' THEN 'PENDING'
      WHEN cf.settlement_status = 'PARTIAL' THEN 'PARTIAL / REVIEW'
      WHEN cf.settlement_status = 'FAILED' THEN 'FAILED / REVIEW'
      ELSE 'MISMATCH / REVIEW'
    END AS reconciliation_result
FROM fact_cashflow cf
JOIN fact_trade t ON t.trade_id = cf.trade_id;

CREATE OR REPLACE VIEW vw_data_quality_exceptions AS
SELECT
    'MISSING_MARKET_PRICE' AS exception_type,
    t.trade_id AS business_key,
    'No market price found for instrument ' || t.instrument_id AS exception_detail
FROM fact_trade t
LEFT JOIN fact_market_price p
  ON p.instrument_id = t.instrument_id
 AND p.price_date = (SELECT MAX(p2.price_date)
                     FROM fact_market_price p2
                     WHERE p2.instrument_id = t.instrument_id)
WHERE t.trade_status = 'ACTIVE' AND p.instrument_id IS NULL

UNION ALL

SELECT
    'INVALID_VALUE_DATE',
    t.trade_id,
    'Value date is earlier than trade date'
FROM fact_trade t
WHERE t.value_date < t.trade_date

UNION ALL

SELECT
    'NONZERO_SETTLEMENT_VARIANCE',
    cf.cashflow_id,
    'Settlement differs from expected amount'
FROM fact_cashflow cf
WHERE cf.settled_amount IS NOT NULL
  AND ABS(cf.settled_amount - cf.expected_amount) > 0.01

UNION ALL

SELECT
    'CANCELLED_TRADE_WITH_CASHFLOW',
    t.trade_id,
    'Cancelled trade has associated cashflow; review business treatment'
FROM fact_trade t
JOIN fact_cashflow cf ON cf.trade_id = t.trade_id
WHERE t.trade_status = 'CANCELLED';
