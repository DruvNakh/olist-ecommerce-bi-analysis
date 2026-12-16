-- =====================================================================
-- Q1: Headline KPIs (all delivered orders)
-- Question: What are the overall revenue, order volume and AOV?
-- Benchmark: 96,478 orders | revenue 13,221,498.11 | freight 2,198,275.64 | AOV 137.04
-- =====================================================================
WITH order_totals AS (
    SELECT o.order_id,
           SUM(i.price)         AS price,
           SUM(i.freight_value) AS freight
    FROM olist.orders o
    JOIN olist.order_items i ON i.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.order_id
)
SELECT COUNT(*)                              AS delivered_orders,
       ROUND(SUM(price), 2)                  AS revenue,
       ROUND(SUM(freight), 2)                AS freight,
       ROUND(SUM(price) / COUNT(*), 2)       AS aov,
       ROUND(SUM(freight) / SUM(price) * 100, 2) AS freight_pct_of_revenue
FROM order_totals;

-- =====================================================================
-- Q2: Monthly revenue with month-over-month growth (trend window)
-- Question: How did revenue and AOV evolve month by month?
-- Benchmark: benchmark_monthly.csv; first row MoM is NULL; Nov 2017 = +52.37%
-- =====================================================================
WITH monthly AS (
    SELECT DATE_TRUNC('month', o.order_purchase_timestamp)::date AS month,
           COUNT(DISTINCT o.order_id) AS orders,
           SUM(i.price)               AS revenue
    FROM olist.orders o
    JOIN olist.order_items i ON i.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp <  '2018-09-01'
    GROUP BY 1
)
SELECT month,
       orders,
       ROUND(revenue, 2)                                   AS revenue,
       ROUND(revenue / orders, 2)                          AS aov,
       ROUND((revenue / LAG(revenue) OVER (ORDER BY month) - 1) * 100, 2) AS revenue_mom_pct,
       ROUND(SUM(revenue) OVER (ORDER BY month), 2)        AS cumulative_revenue
FROM monthly
ORDER BY month;

-- =====================================================================
-- Q3: Year-over-year, same months (Jan-Aug 2017 vs Jan-Aug 2018)
-- Question: How much did the business grow, like for like?
-- Benchmark: orders +139.9% | revenue +141.1% | AOV 136.08 -> 136.75
-- =====================================================================
WITH monthly AS (
    SELECT EXTRACT(YEAR  FROM o.order_purchase_timestamp)::int AS yr,
           EXTRACT(MONTH FROM o.order_purchase_timestamp)::int AS mth,
           COUNT(DISTINCT o.order_id) AS orders,
           SUM(i.price)               AS revenue
    FROM olist.orders o
    JOIN olist.order_items i ON i.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp <  '2018-09-01'
    GROUP BY 1, 2
),
jan_aug AS (
    SELECT yr, SUM(orders) AS orders, SUM(revenue) AS revenue
    FROM monthly
    WHERE mth <= 8
    GROUP BY yr
)
SELECT yr,
       orders,
       ROUND(revenue, 2)          AS revenue,
       ROUND(revenue / orders, 2) AS aov,
       ROUND((orders  * 1.0 / LAG(orders)  OVER (ORDER BY yr) - 1) * 100, 1) AS orders_yoy_pct,
       ROUND((revenue * 1.0 / LAG(revenue) OVER (ORDER BY yr) - 1) * 100, 1) AS revenue_yoy_pct
FROM jan_aug
ORDER BY yr;

-- =====================================================================
-- Q4: Top 10 categories with revenue share and rank
-- Question: Which categories drive revenue, and how concentrated is it?
-- Benchmark: health_beauty 1,233,131.72 (9.33%) | top 10 cumulative 62.43%
-- =====================================================================
WITH cat AS (
    SELECT p.product_category_name_english AS category,
           SUM(i.price)  AS revenue,
           COUNT(*)      AS items_sold
    FROM olist.order_items i
    JOIN olist.orders   o ON o.order_id   = i.order_id
    JOIN olist.products p ON p.product_id = i.product_id
    WHERE o.order_status = 'delivered'
    GROUP BY 1
)
SELECT RANK() OVER (ORDER BY revenue DESC)                              AS rnk,
       category,
       ROUND(revenue, 2)                                                AS revenue,
       items_sold,
       ROUND(revenue / SUM(revenue) OVER () * 100, 2)                   AS share_pct,
       ROUND(SUM(revenue) OVER (ORDER BY revenue DESC) / SUM(revenue) OVER () * 100, 2) AS cumulative_share_pct
FROM cat
ORDER BY rnk
LIMIT 10;