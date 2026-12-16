-- =====================================================================
-- Q9: Delivery performance by customer state
-- Question: Which states get slow or late deliveries?
-- Benchmark: SP 40,494 orders, median 7.2 days, 4.5% late; RJ 12,350, 12.0, 12.1%; total 96,470
-- =====================================================================
WITH d AS (
    SELECT o.order_id, c.customer_state,
           EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400 AS delivery_days,
           (o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date)            AS is_late
    FROM olist.orders o
    JOIN olist.customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND EXISTS (SELECT 1 FROM olist.order_items i WHERE i.order_id = o.order_id)
)
SELECT customer_state,
       COUNT(*)                                                                AS orders,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY delivery_days))::numeric, 1) AS median_days,
       ROUND(AVG(is_late::int) * 100, 2)                                       AS late_pct,
       SUM(is_late::int)                                                       AS late_orders,
       RANK() OVER (ORDER BY AVG(is_late::int) DESC)                           AS late_rank
FROM d
GROUP BY customer_state
HAVING COUNT(*) >= 500
ORDER BY orders DESC;

-- =====================================================================
-- Q10: Is RJ late because of where the seller is?
-- Question: For the 3 biggest customer states, does late % depend on seller location (same state vs other)?
-- Orders with items from several sellers are assigned to the seller of their first item (item 1).
-- No Python benchmark; per-state totals must equal Q9 (SP 40,494 | RJ 12,350 | MG 11,354).
-- =====================================================================
WITH d AS (
    SELECT o.order_id, c.customer_state, s.seller_state,
           (o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date) AS is_late,
           EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400 AS delivery_days
    FROM olist.orders o
    JOIN olist.customers   c ON c.customer_id = o.customer_id
    JOIN olist.order_items i ON i.order_id = o.order_id AND i.order_item_id = 1
    JOIN olist.sellers     s ON s.seller_id = i.seller_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND c.customer_state IN ('SP', 'RJ', 'MG')
)
SELECT customer_state,
       CASE WHEN seller_state = customer_state THEN 'same state'
            WHEN seller_state = 'SP'            THEN 'seller in SP'
            ELSE 'seller elsewhere' END                                      AS route,
       COUNT(*)                                                               AS orders,
       ROUND(AVG(is_late::int) * 100, 2)                                      AS late_pct,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY delivery_days))::numeric, 1) AS median_days
FROM d
GROUP BY 1, 2
ORDER BY 1, 2;

-- =====================================================================
-- Q11: Top 10 sellers by revenue (30+ orders) with delivery and review quality
-- Question: Who are the biggest sellers, and are they reliable?
-- No Python benchmark; check that each seller's revenue <= 13,221,498.11 and rank 1 is plausible.
-- Reviews are one per order (order_reviews.order_id is the key), so the review join is safe at order level.
-- =====================================================================
WITH seller_orders AS (
    SELECT i.seller_id, i.order_id,
           SUM(i.price) AS price
    FROM olist.order_items i
    JOIN olist.orders o ON o.order_id = i.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY i.seller_id, i.order_id
),
seller_stats AS (
    SELECT so.seller_id,
           COUNT(*)                                                         AS orders,
           SUM(so.price)                                                    AS revenue,
           AVG(r.review_score)                                              AS avg_score,
           AVG((o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date)::int)
               FILTER (WHERE o.order_delivered_customer_date IS NOT NULL)   AS late_rate
    FROM seller_orders so
    JOIN olist.orders o ON o.order_id = so.order_id
    LEFT JOIN olist.order_reviews r ON r.order_id = so.order_id
    GROUP BY so.seller_id
    HAVING COUNT(*) >= 30
)
SELECT DENSE_RANK() OVER (ORDER BY revenue DESC) AS rnk,
       ss.seller_id, s.seller_state, orders,
       ROUND(revenue, 2)               AS revenue,
       ROUND(avg_score::numeric, 2)    AS avg_score,
       ROUND(late_rate * 100, 2)       AS late_pct
FROM seller_stats ss
JOIN olist.sellers s ON s.seller_id = ss.seller_id
ORDER BY rnk
LIMIT 10;

-- =====================================================================
-- Q12: Seller concentration and the worst-rated sellers
-- Question: How concentrated are sellers, and which established sellers have the worst reviews?
-- Concentration check: sellers with delivered sales; share of revenue from the top 10% of them.
-- =====================================================================
WITH seller_rev AS (
    SELECT i.seller_id, SUM(i.price) AS revenue
    FROM olist.order_items i
    JOIN olist.orders o ON o.order_id = i.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY i.seller_id
),
tiles AS (
    SELECT seller_id, revenue, NTILE(10) OVER (ORDER BY revenue DESC, seller_id) AS decile
    FROM seller_rev
)
SELECT COUNT(*)                                                   AS sellers_with_sales,
       ROUND(SUM(revenue), 2)                                     AS total_revenue,
       ROUND(SUM(revenue) FILTER (WHERE decile = 1) * 100.0 / SUM(revenue), 2) AS top_decile_share_pct
FROM tiles;

WITH seller_orders AS (
    SELECT i.seller_id, i.order_id
    FROM olist.order_items i
    JOIN olist.orders o ON o.order_id = i.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY i.seller_id, i.order_id
)
SELECT so.seller_id, s.seller_state,
       COUNT(*)                          AS orders,
       ROUND(AVG(r.review_score), 2)     AS avg_score,
       ROUND(AVG((r.review_score = 1)::int) * 100, 1) AS pct_1_star
FROM seller_orders so
JOIN olist.sellers s ON s.seller_id = so.seller_id
JOIN olist.order_reviews r ON r.order_id = so.order_id
GROUP BY so.seller_id, s.seller_state
HAVING COUNT(*) >= 50
ORDER BY avg_score ASC
LIMIT 5;