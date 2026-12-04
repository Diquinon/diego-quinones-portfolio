
-- =====================================================
-- MUREX DATAMART
-- CASHFLOW RECONCILIATION REPORTS
-- =====================================================

-- 1. Detailed reconciliation report

CREATE OR REPLACE VIEW core.vw_cashflow_reconciliation AS

SELECT
    cf.cashflow_id,
    cf.trade_id,
    t.counterparty_id,
    cp.counterparty_name,
    i.instrument_name,
    cf.due_date,
    cf.currency,
    cf.expected_amount,
    cf.settled_amount,

    COALESCE(
        cf.settled_amount,
        0
    ) AS effective_settled_amount,

    cf.expected_amount -
        COALESCE(cf.settled_amount, 0)
        AS outstanding_amount,

    ABS(
        cf.expected_amount -
        COALESCE(cf.settled_amount, 0)
    ) AS variance,

    cf.settlement_status,

    CASE
        WHEN cf.settled_amount IS NULL
            THEN 'NOT_SETTLED'

        WHEN ABS(
            cf.expected_amount - cf.settled_amount
        ) <= 0.01
            THEN 'MATCHED'

        WHEN cf.settlement_status = 'PARTIAL'
            THEN 'PARTIAL_SETTLEMENT'

        ELSE 'SETTLEMENT_DIFFERENCE'
    END AS reconciliation_result

FROM core.fact_cashflow cf

JOIN core.fact_trade t
    ON cf.trade_id = t.trade_id

JOIN core.dim_counterparty cp
    ON t.counterparty_id = cp.counterparty_id

JOIN core.dim_instrument i
    ON t.instrument_id = i.instrument_id;


-- 2. Reconciliation summary by status

CREATE OR REPLACE VIEW core.vw_reconciliation_summary AS

SELECT
    reconciliation_result,
    currency,
    COUNT(*) AS total_cashflows,
    SUM(expected_amount) AS total_expected,
    SUM(effective_settled_amount) AS total_settled,
    SUM(outstanding_amount) AS total_outstanding,
    SUM(variance) AS total_variance

FROM core.vw_cashflow_reconciliation

GROUP BY
    reconciliation_result,
    currency;


-- 3. Reconciliation KPIs

CREATE OR REPLACE VIEW core.vw_reconciliation_kpis AS

SELECT
    COUNT(*) AS total_cashflows,

    SUM(
        CASE
            WHEN reconciliation_result = 'MATCHED'
            THEN 1 ELSE 0
        END
    ) AS matched_cashflows,

    SUM(
        CASE
            WHEN reconciliation_result = 'PARTIAL_SETTLEMENT'
            THEN 1 ELSE 0
        END
    ) AS partial_cashflows,

    SUM(
        CASE
            WHEN reconciliation_result = 'NOT_SETTLED'
            THEN 1 ELSE 0
        END
    ) AS pending_cashflows,

    SUM(
        CASE
            WHEN reconciliation_result = 'SETTLEMENT_DIFFERENCE'
            THEN 1 ELSE 0
        END
    ) AS difference_cashflows

FROM core.vw_cashflow_reconciliation;
