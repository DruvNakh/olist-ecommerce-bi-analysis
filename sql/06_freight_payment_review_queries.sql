-- =====================================================================
-- Q13: Freight burden by customer state
-- Question: Where is shipping most expensive relative to the goods?
-- Benchmark: orders SP 40,501 | RJ 12,350 | MG 11,354; revenue SP 5,067,633.16 | RJ 1,759,651.13 | MG 1,552,481.83
-- =====================================================================
WITH it AS (
    SELECT c.customer_state, i.order_id, i.price, i.freight_value
    FROM olist.order_items i
    JOIN olist.orders    o ON o.order_id    = i.order_id
    JOIN olist.customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
)
SELECT customer_state,
       COUNT(DISTINCT order_id)                                   AS orders,
       ROUND(SUM(price), 2)                                       AS revenue,
       ROUND(SUM(freight_value), 2)                               AS freight,
       ROUND(SUM(freight_value) / SUM(price) * 100, 2)            AS freight_pct_of_price,
       ROUND(SUM(freight_value) / COUNT(DISTINCT order_id), 2)    AS freight_per_order,
       RANK() OVER (ORDER BY SUM(freight_value) / SUM(price) DESC) AS freight_rank
FROM it
GROUP BY customer_state
HAVING COUNT(DISTINCT order_id) >= 500
ORDER BY freight_pct_of_price DESC;

-- =====================================================================
-- Q14: Freight burden by item price band
-- Question: Is freight punishing cheap items? (Step 2.4: freight > price on 3.64% of items)
-- Benchmark: ALL row: revenue 13,221,498.11 | freight % 16.63 | freight > price 3.64%
-- =====================================================================
WITH it AS (
    SELECT i.price, i.freight_value,
           CASE WHEN i.price <  50  THEN '1: under 50'
                WHEN i.price < 100  THEN '2: 50-99'
                WHEN i.price < 200  THEN '3: 100-199'
                WHEN i.price < 500  THEN '4: 200-499'
                ELSE                     '5: 500+' END AS band
    FROM olist.order_items i
    JOIN olist.orders o ON o.order_id = i.order_id
    WHERE o.order_status = 'delivered'
)
SELECT COALESCE(band, 'ALL')                                       AS price_band,
       COUNT(*)                                                    AS items,
       ROUND(SUM(price), 2)                                        AS revenue,
       ROUND(SUM(freight_value) / SUM(price) * 100, 2)             AS freight_pct_of_price,
       ROUND(AVG((freight_value > price)::int) * 100, 2)           AS pct_freight_gt_price
FROM it
GROUP BY ROLLUP (band)
ORDER BY band NULLS LAST;

-- =====================================================================
-- Q15: Payment methods (delivered orders)
-- Question: How do customers pay?
-- Payments are aggregated alone (no join to items).
-- Check: total_value must fall between 15,419,430 and 15,422,701
--        (items + freight 15,419,773.75, adjusted by the payment/item differences found in Step 2.2)
-- Note: "orders" per type overlap (one order can use 2 types), so they will not sum to the order count.
-- =====================================================================
WITH t AS (
    SELECT p.payment_type,
           COUNT(*)                      AS payment_records,
           COUNT(DISTINCT p.order_id)    AS orders,
           SUM(p.payment_value)          AS value,
           AVG(p.payment_installments)   AS avg_installments
    FROM olist.order_payments p
    JOIN olist.orders o ON o.order_id = p.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY p.payment_type
)
SELECT payment_type, payment_records, orders,
       ROUND(value, 2)                           AS payment_value,
       ROUND(value * 100 / SUM(value) OVER (), 2) AS share_of_value_pct,
       ROUND(avg_installments, 2)                AS avg_installments,
       ROUND(SUM(value) OVER (), 2)              AS total_value
FROM t
ORDER BY value DESC;

-- =====================================================================
-- Q16: Review score by delivery delay (reproduces the Python result)
-- Benchmark (orders / avg score / 1-star % of ALL orders):
--   on time 89,936 / 4.29 / 6.58 | 1-3 late 1,870 / 3.29 / 24.87
--   4-7 late 1,802 / 2.10 / 56.83 | 8+ late 2,862 / 1.70 / 67.85
-- pct_1_star_reviewed divides by reviewed orders only (the correct definition).
-- =====================================================================
WITH d AS (
    SELECT o.order_id,
           (o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date) AS days_late,
           r.review_score
    FROM olist.orders o
    LEFT JOIN olist.order_reviews r ON r.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND EXISTS (SELECT 1 FROM olist.order_items i WHERE i.order_id = o.order_id)
)
SELECT CASE WHEN days_late <= 0 THEN '1: on time / early'
            WHEN days_late <= 3 THEN '2: 1-3 days late'
            WHEN days_late <= 7 THEN '3: 4-7 days late'
            ELSE                     '4: 8+ days late' END                       AS delay_bucket,
       COUNT(*)                                                                  AS orders,
       COUNT(review_score)                                                       AS reviewed,
       ROUND(AVG(review_score), 2)                                               AS avg_score,
       ROUND(SUM((review_score = 1)::int) * 100.0 / COUNT(*), 2)                 AS pct_1_star_all_orders,
       ROUND(SUM((review_score = 1)::int) * 100.0 / COUNT(review_score), 2)      AS pct_1_star_reviewed
FROM d
GROUP BY 1
ORDER BY 1;

-- =====================================================================
-- Q17: RJ lane test, estimate vs actual (SP-based sellers only)
-- Question: Is RJ late because deliveries are slower, or because the promised date is tighter?
-- slack = estimated days minus actual days (negative = late).
-- Check: orders SP 30,735 | RJ 8,158 | MG 7,440 (same as Q10)
-- =====================================================================
WITH d AS (
    SELECT c.customer_state,
           EXTRACT(EPOCH FROM (o.order_estimated_delivery_date  - o.order_purchase_timestamp)) / 86400 AS est_days,
           EXTRACT(EPOCH FROM (o.order_delivered_customer_date  - o.order_purchase_timestamp)) / 86400 AS act_days,
           (o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date)            AS is_late
    FROM olist.orders o
    JOIN olist.customers   c ON c.customer_id = o.customer_id
    JOIN olist.order_items i ON i.order_id = o.order_id AND i.order_item_id = 1
    JOIN olist.sellers     s ON s.seller_id = i.seller_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND s.seller_state = 'SP'
      AND c.customer_state IN ('SP', 'RJ', 'MG')
)
SELECT customer_state,
       COUNT(*)                                                                        AS orders,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY est_days))::numeric, 1)      AS median_est_days,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY act_days))::numeric, 1)      AS median_actual_days,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY est_days - act_days))::numeric, 1) AS median_slack_days,
       ROUND(AVG(is_late::int) * 100, 2)                                               AS late_pct
FROM d
GROUP BY customer_state
ORDER BY customer_state;

-- =====================================================================
-- Q17b: RJ lane tail test (SP-based sellers only)
-- Question: Do RJ orders have a worse worst-case, even though the median looks similar to MG?
-- slack = estimated days minus actual days; slack_p05 = the worst 5% of orders.
-- Check: orders SP 30,735 | RJ 8,158 | MG 7,440 (same as Q17)
-- =====================================================================
WITH d AS (
    SELECT c.customer_state,
           EXTRACT(EPOCH FROM (o.order_estimated_delivery_date - o.order_purchase_timestamp)) / 86400 AS est_days,
           EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400 AS act_days
    FROM olist.orders o
    JOIN olist.customers   c ON c.customer_id = o.customer_id
    JOIN olist.order_items i ON i.order_id = o.order_id AND i.order_item_id = 1
    JOIN olist.sellers     s ON s.seller_id = i.seller_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND s.seller_state = 'SP'
      AND c.customer_state IN ('SP', 'RJ', 'MG')
)
SELECT customer_state,
       COUNT(*) AS orders,
       ROUND((PERCENTILE_CONT(0.05) WITHIN GROUP (ORDER BY est_days - act_days))::numeric, 1) AS slack_p05,
       ROUND((PERCENTILE_CONT(0.10) WITHIN GROUP (ORDER BY est_days - act_days))::numeric, 1) AS slack_p10,
       ROUND((PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY est_days - act_days))::numeric, 1) AS slack_p25,
       ROUND((PERCENTILE_CONT(0.90) WITHIN GROUP (ORDER BY act_days))::numeric, 1)            AS actual_p90,
       ROUND((PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY act_days))::numeric, 1)            AS actual_p95
FROM d
GROUP BY customer_state
ORDER BY customer_state;