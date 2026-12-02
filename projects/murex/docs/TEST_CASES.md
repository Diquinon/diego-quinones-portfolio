# Test cases / Casos de prueba

Run `sql/01_schema.sql` through `sql/05_business_reports.sql` in order.

| ID | Test | Expected behaviour |
|---|---|---|
| TC01 | Load seed scripts | 8 trades, 4 counterparties, 4 instruments, 4 prices, 7 cashflows |
| TC02 | Duplicate `source_trade_ref` | Rejected by unique constraint |
| TC03 | Invalid `buy_sell` value | Rejected by CHECK constraint |
| TC04 | Unknown counterparty key | Rejected by foreign key |
| TC05 | Trade with missing market price | Flagged by `vw_data_quality_exceptions` if active |
| TC06 | Partial cashflow | `PARTIAL / REVIEW` |
| TC07 | Settled cashflow within 0.01 | `MATCHED` |
| TC08 | Settled cashflow outside 0.01 | `MISMATCH / REVIEW` |
| TC09 | Cancelled trade linked to cashflow | Flagged for business review |

The supplied seed data intentionally includes a partial cashflow for demonstration. The quality exception view should return that variance. It also includes a cancelled trade with a cashflow to illustrate a review rule.
