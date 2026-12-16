-- =====================================================================
-- Q22: Delivery estimate vs actual (verifies insight 7)
-- Population: delivered orders with items and a delivery date (96,470)
-- Benchmark: avg_actual_days 12.56 | pct_late 6.77 | Python: mean estimate about 23.7
-- =====================================================================
WITH d AS (
    SELECT EXTRACT(EPOCH FROM (o.order_estimated_delivery_date - o.order_purchase_timestamp)) / 86400 AS est_days,
           EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400 AS act_days,
           (o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date)              AS days_late
    FROM olist.orders o
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND EXISTS (SELECT 1 FROM olist.order_items i WHERE i.order_id = o.order_id)
)
SELECT COUNT(*)                                                      AS orders,
       ROUND(AVG(est_days)::numeric, 2)                              AS avg_est_days,
       ROUND(AVG(act_days)::numeric, 2)                              AS avg_actual_days,
       ROUND(AVG(est_days - act_days)::numeric, 2)                   AS avg_gap_days,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY est_days - act_days))::numeric, 1) AS median_gap_days,
       ROUND(AVG((days_late <= -7)::int) * 100, 2)                   AS pct_7plus_days_early,
       ROUND(AVG((days_late > 0)::int) * 100, 2)                     AS pct_late
FROM d;

-- =====================================================================
-- Q23: Review profile of delivered orders (ties to the Power BI Total row)
-- Benchmark: delivered_orders 96,478 | reviewed_orders 95,832 | avg_score 4.156 | pct_1_star 9.76
-- =====================================================================
SELECT COUNT(*)                                       AS delivered_orders,
       COUNT(r.review_score)                          AS reviewed_orders,
       ROUND(AVG(r.review_score), 3)                  AS avg_score,
       ROUND(AVG((r.review_score = 1)::int) * 100, 2) AS pct_1_star,
       ROUND(AVG((r.review_score = 5)::int) * 100, 2) AS pct_5_star
FROM olist.orders o
LEFT JOIN olist.order_reviews r ON r.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND EXISTS (SELECT 1 FROM olist.order_items i WHERE i.order_id = o.order_id);

-- =====================================================================
-- Q24: RJ vs the rest of Brazil, severe delays and reviews (tests insight 14)
-- Benchmark (RJ row, from Power BI): orders 12,350 | 8+ days late 871 | avg_score 3.965 | pct_1_star 14.75
-- Rest row: orders should be 84,120 (96,470 - 12,350) and orders_8plus_late 1,991 (2,862 - 871)
-- =====================================================================
WITH d AS (
    SELECT (c.customer_state = 'RJ') AS is_rj,
           (o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date) AS days_late,
           r.review_score
    FROM olist.orders o
    JOIN olist.customers c ON c.customer_id = o.customer_id
    LEFT JOIN olist.order_reviews r ON r.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND EXISTS (SELECT 1 FROM olist.order_items i WHERE i.order_id = o.order_id)
)
SELECT CASE WHEN is_rj THEN 'RJ' ELSE 'rest of Brazil' END AS region,
       COUNT(*)                                            AS orders,
       COUNT(*) FILTER (WHERE days_late >= 8)              AS orders_8plus_late,
       ROUND(AVG((days_late >= 8)::int) * 100, 2)          AS pct_8plus_late,
       ROUND(AVG(review_score), 3)                         AS avg_score,
       ROUND(AVG((review_score = 1)::int) * 100, 2)        AS pct_1_star
FROM d
GROUP BY is_rj
ORDER BY is_rj DESC;

-- =====================================================================
-- Q25: Busiest days (verifies the Black Friday figures, insight 4)
-- Population: delivered orders with items, purchased Jan 2017 to Aug 2018
-- Benchmark (Python): top 5 days = 24 Nov 1,147 | 25 Nov 487 | 27 Nov 395 | 26 Nov 382 | 28 Nov 372; median day 148
-- =====================================================================
WITH daily AS (
    SELECT o.order_purchase_timestamp::date AS day,
           COUNT(DISTINCT o.order_id)       AS orders
    FROM olist.orders o
    JOIN olist.order_items i ON i.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp <  '2018-09-01'
    GROUP BY 1
),
med AS (
    SELECT (PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY orders))::numeric AS median_orders FROM daily
)
SELECT d.day, d.orders,
       ROUND(m.median_orders, 1)            AS median_daily_orders,
       ROUND(d.orders / m.median_orders, 2) AS times_median_day
FROM daily d CROSS JOIN med m
ORDER BY d.orders DESC
LIMIT 5;

-- =====================================================================
-- Q26: RJ late orders inside vs outside Nov 2017 - Mar 2018 (verifies the ~77%, insight 3)
-- Population: delivered orders with items and a delivery date, RJ customers, all dates
-- Check: orders total 12,350 and late orders total 1,495 (Q9)
-- =====================================================================
WITH d AS (
    SELECT (o.order_purchase_timestamp >= '2017-11-01' AND o.order_purchase_timestamp < '2018-04-01') AS in_episode,
           (o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date)            AS is_late
    FROM olist.orders o
    JOIN olist.customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND EXISTS (SELECT 1 FROM olist.order_items i WHERE i.order_id = o.order_id)
      AND c.customer_state = 'RJ'
)
SELECT in_episode,
       COUNT(*)                                                         AS orders,
       SUM(is_late::int)                                                AS late_orders,
       ROUND(AVG(is_late::int) * 100, 2)                                AS late_pct,
       ROUND(SUM(is_late::int) * 100.0 / SUM(SUM(is_late::int)) OVER (), 2) AS share_of_rj_late_pct
FROM d
GROUP BY in_episode
ORDER BY in_episode DESC;

-- =====================================================================
-- Q27: RJ vs the rest of Brazil, review score within each delay bucket (insight 3)
-- Check: RJ orders per bucket 10,855 / 297 / 327 / 871 (Power BI); rest 79,081 / 1,573 / 1,475 / 1,991
-- =====================================================================
WITH d AS (
    SELECT (c.customer_state = 'RJ') AS is_rj,
           (o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date) AS days_late,
           r.review_score
    FROM olist.orders o
    JOIN olist.customers c ON c.customer_id = o.customer_id
    LEFT JOIN olist.order_reviews r ON r.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND EXISTS (SELECT 1 FROM olist.order_items i WHERE i.order_id = o.order_id)
)
SELECT CASE WHEN is_rj THEN 'RJ' ELSE 'rest of Brazil' END AS region,
       CASE WHEN days_late <= 0 THEN '1: on time / early'
            WHEN days_late <= 3 THEN '2: 1-3 days late'
            WHEN days_late <= 7 THEN '3: 4-7 days late'
            ELSE                     '4: 8+ days late' END   AS delay_bucket,
       COUNT(*)                                              AS orders,
       COUNT(review_score)                                   AS reviewed,
       ROUND(AVG(review_score), 3)                           AS avg_score,
       ROUND(AVG((review_score = 1)::int) * 100, 2)          AS pct_1_star
FROM d
GROUP BY is_rj, 2
ORDER BY is_rj DESC, 2;