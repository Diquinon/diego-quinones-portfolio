
-- ============================================================
-- 06_counterparty_exposure_view.sql
-- MUREX DATAMART - COUNTERPARTY EXPOSURE
-- ============================================================

CREATE OR REPLACE VIEW main.vw_counterparty_exposure AS

WITH counterparty_exposure AS (

    SELECT
        counterparty_name,
        counterparty_country,
        currency,

        COUNT(*) AS active_trades,

        SUM(signed_notional) AS net_signed_notional,

        SUM(
            COALESCE(illustrative_market_value, 0)
        ) AS illustrative_market_value,

        SUM(
            ABS(COALESCE(illustrative_market_value, 0))
        ) AS gross_market_value

    FROM main.vw_trade_enriched

    WHERE trade_status = 'ACTIVE'

    GROUP BY
        counterparty_name,
        counterparty_country,
        currency
),

currency_totals AS (

    SELECT
        currency,
        SUM(gross_market_value) AS total_currency_exposure

    FROM counterparty_exposure

    GROUP BY currency
)

SELECT
    e.counterparty_name,
    e.counterparty_country,
    e.currency,
    e.active_trades,
    e.net_signed_notional,
    e.illustrative_market_value,
    e.gross_market_value,

    CASE
        WHEN t.total_currency_exposure > 0
        THEN ROUND(
            100.0 * e.gross_market_value
            / t.total_currency_exposure,
            2
        )
        ELSE 0
    END AS exposure_concentration_pct

FROM counterparty_exposure e

JOIN currency_totals t
    ON e.currency = t.currency;
