-- Yumio - Squad 5 - 03_business_queries.sql: analytics (joins, aggregates, CTEs, window functions) and locking.
USE yumio;

-- Q1. Monthly revenue and growth against the previous month. [CTE, LAG]
--     The first and the current month are incomplete, so their growth is not meaningful.
WITH monthly AS (
  SELECT DATE_FORMAT(sales_date, '%Y-%m') AS month, SUM(orders) AS orders, SUM(revenue) AS revenue
  FROM v_daily_sales GROUP BY DATE_FORMAT(sales_date, '%Y-%m')
)
SELECT month, orders, revenue,
       ROUND(100 * (revenue / LAG(revenue) OVER (ORDER BY month) - 1), 1) AS growth_pct
FROM monthly ORDER BY month;

-- Q2. Last 14 days with a 7-day moving average; days without sales count as zero. [recursive CTE, window frame]
WITH RECURSIVE calendar AS (
  SELECT CURDATE() - INTERVAL 20 DAY AS day
  UNION ALL SELECT day + INTERVAL 1 DAY FROM calendar WHERE day < CURDATE() - INTERVAL 1 DAY
), daily AS (
  SELECT c.day, COALESCE(s.revenue, 0) AS revenue,
         ROUND(AVG(COALESCE(s.revenue, 0)) OVER (ORDER BY c.day ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2) AS avg_7_days
  FROM calendar c LEFT JOIN v_daily_sales s ON s.sales_date = c.day
)
SELECT * FROM daily WHERE day >= CURDATE() - INTERVAL 14 DAY ORDER BY day;

-- Q3. Store ranking with lost orders and delivery time. [LEFT JOIN view, RANK]
SELECT RANK() OVER (ORDER BY revenue DESC) AS position, store_name, delivered_orders, revenue,
       ROUND(100 * lost_orders / NULLIF(orders, 0), 1) AS lost_pct, avg_minutes
FROM v_store_performance WHERE is_active ORDER BY position;

-- Q4. Customer segments by recency, frequency and money. [2 CTEs, NTILE, masked customer data]
WITH rfm AS (
  SELECT o.customer_id, DATEDIFF(CURDATE(), MAX(o.placed_at)) AS days_since, COUNT(*) AS orders, SUM(t.total) AS spent
  FROM orders o JOIN v_order_totals t ON t.order_id = o.order_id
  WHERE o.status = 'DELIVERED' GROUP BY o.customer_id
), scored AS (
  SELECT rfm.*, NTILE(3) OVER (ORDER BY days_since DESC) AS r, NTILE(3) OVER (ORDER BY spent) AS m FROM rfm
)
SELECT CASE WHEN r = 3 AND m = 3 THEN 'Champion' WHEN m = 3 THEN 'Big spender, slipping away'
            WHEN r = 3 THEN 'Recent, small baskets' WHEN r = 1 THEN 'Inactive' ELSE 'Regular' END AS segment,
       COUNT(*) AS customers, ROUND(AVG(orders), 1) AS avg_orders, ROUND(AVG(spent), 2) AS avg_spent
FROM scored GROUP BY segment ORDER BY avg_spent DESC;

-- Q5. Creators: sales, 3 % commission and rating. [joins on two aggregated CTEs, HAVING-style filter]
WITH rating AS (
  SELECT r.creator_id, ROUND(AVG(rr.score), 2) AS avg_rating, COUNT(*) AS ratings
  FROM recipes r JOIN recipe_ratings rr ON rr.recipe_id = r.recipe_id GROUP BY r.creator_id
)
SELECT e.creator, e.delivered_sales, e.earnings, rating.avg_rating, rating.ratings
FROM v_creator_earnings e LEFT JOIN rating ON rating.creator_id = e.creator_id
WHERE e.delivered_sales > 1000 ORDER BY e.earnings DESC;

-- Q6. Top 2 products in each category. [CTE, DENSE_RANK with PARTITION BY]
WITH sold AS (
  SELECT p.category, p.product_name, SUM(oi.quantity) AS units,
         DENSE_RANK() OVER (PARTITION BY p.category ORDER BY SUM(oi.quantity) DESC) AS place
  FROM order_items oi
  JOIN orders o   ON o.order_id = oi.order_id AND o.status = 'DELIVERED'
  JOIN products p ON p.product_id = oi.product_id
  GROUP BY p.product_id
)
SELECT * FROM sold WHERE place <= 2 ORDER BY category, place;

-- Q7. Products often bought together from different sources: two recipes, or a recipe and the market. [self join, HAVING]
SELECT a.product_name AS product_a, b.product_name AS product_b, COUNT(*) AS orders_together
FROM order_items x
JOIN order_items y ON y.order_id = x.order_id AND y.product_id > x.product_id
                  AND NOT (x.source_recipe_id <=> y.source_recipe_id)
JOIN products a ON a.product_id = x.product_id
JOIN products b ON b.product_id = y.product_id
GROUP BY x.product_id, y.product_id HAVING COUNT(*) >= 5
ORDER BY orders_together DESC, product_a, product_b LIMIT 10;

-- Q8. Customers who registered but never ordered. [LEFT JOIN ... IS NULL]
SELECT c.user_id, c.full_name, c.email, c.created_at
FROM v_customers_masked c LEFT JOIN orders o ON o.customer_id = c.user_id
WHERE o.order_id IS NULL;

-- Q9. Which recipes cannot be bought completely in which store right now? [4-way join, conditional aggregate, HAVING]
SELECT s.store_name, r.title, COUNT(*) AS ingredients,
       SUM(COALESCE(i.stock_qty, 0) = 0) AS sold_out,
       GROUP_CONCAT(IF(COALESCE(i.stock_qty, 0) = 0, p.product_name, NULL) SEPARATOR ', ') AS missing
FROM stores s
JOIN recipes r             ON r.status = 'APPROVED'
JOIN recipe_ingredients ri ON ri.recipe_id = r.recipe_id
JOIN products p            ON p.product_id = ri.product_id
LEFT JOIN inventory i      ON i.store_id = s.store_id AND i.product_id = ri.product_id
WHERE s.is_active
GROUP BY s.store_id, r.recipe_id HAVING sold_out > 0
ORDER BY s.store_name, r.title;

-- Q10. Reorder list: stock that lasts less than 14 days at the speed of the last 30 days. [CTE, arithmetic]
WITH speed AS (
  SELECT o.store_id, oi.product_id, SUM(oi.quantity) / 30 AS per_day
  FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
  WHERE o.status = 'DELIVERED' AND o.placed_at >= NOW() - INTERVAL 30 DAY
  GROUP BY o.store_id, oi.product_id
)
SELECT s.store_name, p.product_name, i.stock_qty, ROUND(v.per_day, 2) AS sold_per_day, FLOOR(i.stock_qty / v.per_day) AS days_left
FROM speed v
JOIN inventory i ON i.store_id = v.store_id AND i.product_id = v.product_id
JOIN stores s    ON s.store_id = v.store_id
JOIN products p  ON p.product_id = v.product_id AND p.is_active
WHERE i.stock_qty / v.per_day < 14 ORDER BY days_left, sold_per_day DESC LIMIT 15;

-- Q11. Frozen price against today's price (BR-09).
SELECT p.product_name, oi.unit_price AS paid, p.price AS price_now, COUNT(*) AS order_lines
FROM order_items oi JOIN products p ON p.product_id = oi.product_id
WHERE oi.unit_price <> p.price GROUP BY p.product_id, oi.unit_price;

-- Q12. Gapless numbering audit: gaps must be 0 and last_no must equal invoices. [LAG in a CTE]
WITH numbered AS (
  SELECT invoice_year, seq_no, seq_no - LAG(seq_no, 1, 0) OVER (PARTITION BY invoice_year ORDER BY seq_no) AS step FROM invoices
)
SELECT n.invoice_year, COUNT(*) AS invoices, MAX(n.seq_no) AS last_no, SUM(n.step <> 1) AS gaps,
       (SELECT COUNT(*) FROM orders o LEFT JOIN invoices i ON i.order_id = o.order_id
        WHERE o.status = 'DELIVERED' AND i.order_id IS NULL) AS delivered_without_invoice
FROM numbered n GROUP BY n.invoice_year;

-- T1. Pessimistic lock: reserve 1 fresh cream in Kadikoy. Another session that runs the same SELECT
--     waits until this transaction ends. sp_checkout uses the same pattern for a whole cart;
--     04_concurrency_demo.sql shows it with two sessions.
START TRANSACTION;
SELECT stock_qty FROM inventory WHERE store_id = 2 AND product_id = 2 FOR UPDATE;
UPDATE inventory SET stock_qty = stock_qty - 1 WHERE store_id = 2 AND product_id = 2 AND stock_qty >= 1;
SELECT stock_qty AS inside_transaction FROM inventory WHERE store_id = 2 AND product_id = 2;
ROLLBACK;
SELECT stock_qty AS after_rollback FROM inventory WHERE store_id = 2 AND product_id = 2;
