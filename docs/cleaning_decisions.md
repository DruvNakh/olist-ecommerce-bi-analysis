# Cleaning Decisions Log

Raw data in `data/raw/` is never modified. Cleaning is done by `scripts/03_clean_data.py` and written to `data/cleaned/`.
Validation: 15 PASS checks in the script, row counts read back from each exported file, then row counts and benchmarks re-checked after loading into PostgreSQL.

## Decisions

| # | Table | Issue found | Decision | Reason |
|---|---|---|---|---|
| 1 | orders | Dates stored as text | Convert the 5 timestamp columns to datetime (the script asserts no new nulls are created) | Needed for delivery metrics |
| 2 | orders | 160 / 1,783 / 2,965 nulls in approved / carrier / customer delivery dates | Keep nulls | Missing means the event had not happened yet |
| 3 | orders | 8 delivered orders lack order_delivered_customer_date | Keep; exclude from delivery-time and late metrics | Delivery time cannot be computed |
| 4 | orders | 775 orders have no items (603 unavailable, 164 canceled, 5 created, 2 invoiced, 1 shipped) | Keep | Needed for order-status analysis; they carry no revenue |
| 5 | order_items | shipping_limit_date stored as text | Convert to datetime | Consistency |
| 6 | order_payments | 9 zero-value payments (4 voucher on delivered, 2 voucher on shipped, 3 not_defined on canceled); 2 credit-card rows with 0 installments | Keep and document | Tiny; deleting would break order totals |
| 7 | order_reviews | 547 orders have more than one review row | Keep the latest per order (by review_answer_timestamp, then creation date, then review_id); 551 rows removed (99,224 to 98,673) | One review per order avoids join fan-out |
| 8 | order_reviews | Line breaks inside comments | Replace with spaces | Safer CSV import into PostgreSQL |
| 9 | products | 610 null categories | Set to 'unknown' (1.29% of delivered revenue) | Keeps products in category analysis |
| 10 | products | 2 categories lack a translation | Added manually: pc_gamer stays pc_gamer; portateis_cozinha_e_preparadores_de_alimentos becomes portable_kitchen_food_preparers | Complete category labels |
| 11 | products | Misspelled column names (lenght) | Rename to length | Readability |
| 12 | customers, sellers | Zip prefixes lose leading zeros when read as numbers | Read as text and left-pad to 5 digits | Preserve identifiers |
| 13 | customers, sellers | Text consistency | Trim; city lowercase; state uppercase (customer cities stayed at 4,119 unique, so the raw names were already consistent) | Clean grouping |
| 14 | geolocation | About 1M rows, many per zip | Excluded from the cleaned set | Not needed; geography uses customer and seller state and city |
| 15 | orders | 306 deliveries took over 60 days (64 over 100); 13 took under 1 day | Keep | Real events or rare cases; report medians and percentiles |
| 16 | order_items | 115 items priced over R$2,000 (max R$6,735); freight exceeds price on 3.64% of items; 381 items have zero freight | Keep | No evidence of error |
| 17 | orders | 166 orders have carrier pickup before purchase; 23 have customer delivery before carrier pickup | Keep | Source-system timing errors; delivery time is measured purchase to customer delivery, which they do not affect |
| 18 | orders / payments | 1 delivered order (bfbd0f9bdef84302105ad712db648a6c, items R$143.46) has no payment record | Keep its item revenue and flag it | Revenue is item-based |

## Reconciliation of payments vs items (Step 2.2)

Payments total R$16,008,872.12; items price plus freight total R$15,843,553.24. The gap of R$165,318.88 breaks down as:

| Component | Amount (R$) |
|---|---|
| Payments on the 775 orders that have no items | +162,591.95 |
| Net difference on the 98,665 orders with both items and payments | +2,870.39 |
| The delivered order with items but no payment | -143.46 |
| **Total** | **165,318.88** |

- 98,276 of 98,665 matched orders (99.6%) are within R$0.01. 297 have payment above items and 92 below.
- Installment interest is not a material driver: only 0.4% to 0.9% of credit-card orders show payment above items, even at 7 or more installments.
- Payments are therefore **not** used for revenue.

## Final metric definitions

- **Revenue** = SUM(order_items.price) for delivered orders (R$13,221,498.11, 96,478 orders). Freight (R$2,198,275.64, 16.63% of revenue) is reported separately.
- **AOV** = revenue / delivered orders with items = R$137.04 (item price basis, excluding freight).
- **Late delivery** = delivered date (date part) after estimated date (date part), on delivered orders with a delivery date (96,470 orders; 6,534 late; 6.77%).
- **Delivery days** = purchase timestamp to customer delivery timestamp.
- **Trend window** = Jan 2017 to Aug 2018 (20 months; 99.7% of delivered revenue). Rows outside the window are kept in the database; the window is applied in analysis.
- **Repeat customers** use customer_unique_id (2,801 of 93,358 delivered-order customers, 3.00%).
- **Review metrics** use one review per order; one-star share is calculated among reviewed orders only.
- Medians and percentiles are reported next to means because price and delivery time are right-skewed.

## Load and model decisions

- PostgreSQL schema `olist`; money as NUMERIC(10,2); zip prefixes as CHAR(5); order_reviews keyed by order_id; composite keys for order_items and order_payments.
- Loaded in foreign-key order inside one transaction; row counts and four benchmarks verified (96,478 delivered orders, R$13,221,498.11 revenue, R$2,198,275.64 freight, R$16,008,872.12 payments).
- Power BI reads reporting views that contain delivered orders only. The two fact tables are never related to each other; both connect to shared dimensions.
- Order-level attributes (delivery days, late flag, review score) are repeated on each item row, so Power BI measures average them once per order.
