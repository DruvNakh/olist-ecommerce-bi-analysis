# SQL Analysis Index (PostgreSQL, schema `olist`)

Revenue = SUM(order_items.price) for delivered orders. Every query aggregates to one row per order
(or month/customer/seller) before joining. All results were reconciled to the Python benchmarks in docs/.

| File | Queries | Topic |
|---|---|---|
| 01_create_schema.sql | - | Tables, keys, indexes |
| 02_validate_load.sql | - | Row counts and load checks |
| 03_revenue_queries.sql | Q1-Q4 | KPIs, monthly growth (LAG), YoY, category share |
| 04_customer_queries.sql | Q5-Q8 | Repeat purchasing, first vs later orders, NTILE segments |
| 05_delivery_seller_queries.sql | Q9-Q12 | Delivery by state, RJ lane test, seller ranking (DENSE_RANK) |
| 06_freight_payment_review_queries.sql | Q13-Q17b | Freight, payments, reviews vs delay, RJ estimate/tail tests |
| 07_trend_category_seller_queries.sql | Q18-Q20 | Late-rate trend, category quality, worst sellers |
| 08_kpi_reference.sql | - | One-row KPI reference (orders, revenue, AOV, customers, repeat rate, delivery days, late %, review score); Power BI cards must match |
| 09_powerbi_views.sql | - | Star-schema views for Power BI |
| 10_insight_verification.sql | Q22-Q24 | Insight verification (estimates, review profile, RJ review gap) | 