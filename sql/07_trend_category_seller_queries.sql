-- =====================================================================
-- Q18: Late-delivery rate by month, overall and RJ vs the rest (trend window)
-- Question: Is lateness steady, or concentrated in specific months? Is RJ's problem constant?
-- Uses LAG for the month-over-month change in percentage points.
-- Check: the second statement (full date range) must give 96,470 orders | 6,534 late | 6.77%
-- =====================================================================
WITH d AS (
    SELECT DATE_TRUNC('month', o.order_purchase_timestamp)::date AS month,
           c.customer_state,
           (o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date) AS is_late
    FROM olist.orders o
    JOIN olist.customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND EXISTS (SELECT 1 FROM olist.order_items i WHERE i.order_id = o.order_id)
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp <  '2018-09-01'
),
m AS (
    SELECT month,
           COUNT(*)                                                AS orders,
           SUM(is_late::int)                                       AS late_orders,
           AVG(is_late::int) * 100                                 AS late_pct,
           COUNT(*) FILTER (WHERE customer_state = 'RJ')           AS rj_orders,
           AVG(is_late::int) FILTER (WHERE customer_state = 'RJ')  * 100 AS rj_late_pct,
           AVG(is_late::int) FILTER (WHERE customer_state <> 'RJ') * 100 AS non_rj_late_pct
    FROM d
    GROUP BY month
)
SELECT month, orders, late_orders,
       ROUND(late_pct, 2)                                          AS late_pct,
       ROUND(late_pct - LAG(late_pct) OVER (ORDER BY month), 2)    AS change_pts,
       rj_orders,
       ROUND(rj_late_pct, 2)                                       AS rj_late_pct,
       ROUND(non_rj_late_pct, 2)                                   AS non_rj_late_pct
FROM m
ORDER BY month;

-- Q18 check (full date range, no window)
SELECT COUNT(*)                                   AS orders,
       SUM(is_late::int)                          AS late_orders,
       ROUND(AVG(is_late::int) * 100, 2)          AS late_pct
FROM (
    SELECT (o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date) AS is_late
    FROM olist.orders o
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND EXISTS (SELECT 1 FROM olist.order_items i WHERE i.order_id = o.order_id)
) x;

-- =====================================================================
-- Q19: Best and worst categories by review score (300+ orders)
-- Question: Which categories disappoint customers most?
-- Check: a category's revenue must equal its revenue in Q4 / benchmark_category.csv.
-- =====================================================================
WITH co AS (
    SELECT p.product_category_name_english AS category, i.order_id, SUM(i.price) AS price
    FROM olist.order_items i
    JOIN olist.orders   o ON o.order_id   = i.order_id
    JOIN olist.products p ON p.product_id = i.product_id
    WHERE o.order_status = 'delivered'
    GROUP BY 1, 2
),
cat AS (
    SELECT co.category,
           COUNT(*)                                  AS orders,
           SUM(co.price)                             AS revenue,
           COUNT(r.review_score)                     AS reviewed,
           AVG(r.review_score)                       AS avg_score,
           AVG((r.review_score = 1)::int) * 100      AS pct_1_star
    FROM co
    LEFT JOIN olist.order_reviews r ON r.order_id = co.order_id
    GROUP BY co.category
    HAVING COUNT(*) >= 300
),
ranked AS (
    SELECT *, RANK() OVER (ORDER BY avg_score)      AS worst_rank,
              RANK() OVER (ORDER BY avg_score DESC) AS best_rank
    FROM cat
)
SELECT worst_rank, best_rank, category, orders,
       ROUND(revenue, 2)   AS revenue,
       ROUND(avg_score::numeric, 2) AS avg_score,
       ROUND(pct_1_star::numeric, 1) AS pct_1_star
FROM ranked
WHERE worst_rank <= 5 OR best_rank <= 5
ORDER BY avg_score;

-- =====================================================================
-- Q20: The 5 worst-rated established sellers in detail
-- Question: What do the worst-rated sellers sell, and are they also late?
-- Check: the same 5 sellers as Q12 (107 / 184 / 96 / 79 / 69 orders).
-- late_pct here covers reviewed orders only (same population as the review score).
-- Platform reference: avg review 4.156, late 6.77%.
-- =====================================================================
WITH seller_orders AS (
    SELECT i.seller_id, i.order_id
    FROM olist.order_items i
    JOIN olist.orders o ON o.order_id = i.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY i.seller_id, i.order_id
),
stats AS (
    SELECT so.seller_id,
           COUNT(*)                AS orders,
           AVG(r.review_score)     AS avg_score,
           AVG((o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date)::int)
               FILTER (WHERE o.order_delivered_customer_date IS NOT NULL) AS late_rate
    FROM seller_orders so
    JOIN olist.orders        o ON o.order_id = so.order_id
    JOIN olist.order_reviews r ON r.order_id = so.order_id
    GROUP BY so.seller_id
    HAVING COUNT(*) >= 50
),
worst AS (
    SELECT *, ROW_NUMBER() OVER (ORDER BY avg_score, seller_id) AS rn FROM stats
),
top_cat AS (
    SELECT i.seller_id, p.product_category_name_english AS category,
           ROW_NUMBER() OVER (PARTITION BY i.seller_id
                              ORDER BY COUNT(*) DESC, p.product_category_name_english) AS rn
    FROM olist.order_items i
    JOIN olist.orders   o ON o.order_id   = i.order_id
    JOIN olist.products p ON p.product_id = i.product_id
    WHERE o.order_status = 'delivered'
    GROUP BY i.seller_id, p.product_category_name_english
)
SELECT w.rn, w.seller_id, s.seller_state, w.orders,
       ROUND(w.avg_score, 2)       AS avg_score,
       ROUND(w.late_rate * 100, 2) AS late_pct,
       tc.category                 AS main_category
FROM worst w
JOIN olist.sellers s ON s.seller_id = w.seller_id
JOIN top_cat tc      ON tc.seller_id = w.seller_id AND tc.rn = 1
WHERE w.rn <= 5
ORDER BY w.rn;