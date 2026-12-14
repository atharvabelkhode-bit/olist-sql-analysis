-- =====================================================================
-- OLIST E-COMMERCE SQL ANALYSIS (MySQL 8)
-- Author : Atharva Belkhode
-- Dataset: Brazilian E-Commerce Public Dataset by Olist (Kaggle)
-- Goal   : Answer real business questions about growth, customers,
--          delivery, products, sellers and payments.
--
-- HOW TO USE THIS FILE
--   1. Open it in MySQL Workbench: File > Open SQL Script
--   2. Run ONE block at a time: select it, then press Ctrl + Enter
--   3. Do not clear the editor. Save often with Ctrl + S.
-- =====================================================================

CREATE DATABASE IF NOT EXISTS olist;
USE olist;

-- =====================================================================
-- PART 1: SETUP
-- CSV files must be copied into MySQL's Uploads folder first:
-- C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/
-- Already done earlier: customers, orders, order_items, products,
-- category translation. NEW to run: reviews, sellers, payments.
-- =====================================================================

-- 1.1 Customers
CREATE TABLE olist_customers_dataset (
    customer_id VARCHAR(50),
    customer_unique_id VARCHAR(50),
    customer_zip_code_prefix INT,
    customer_city VARCHAR(100),
    customer_state CHAR(2)
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_customers_dataset.csv'
INTO TABLE olist_customers_dataset
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- 1.2 Orders (blank dates become NULL)
CREATE TABLE olist_orders_dataset (
    order_id VARCHAR(50),
    customer_id VARCHAR(50),
    order_status VARCHAR(20),
    order_purchase_timestamp DATETIME,
    order_approved_at DATETIME,
    order_delivered_carrier_date DATETIME,
    order_delivered_customer_date DATETIME,
    order_estimated_delivery_date DATETIME
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_orders_dataset.csv'
INTO TABLE olist_orders_dataset
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, customer_id, order_status, order_purchase_timestamp, @approved, @carrier, @delivered, order_estimated_delivery_date)
SET order_approved_at = NULLIF(@approved, ''),
    order_delivered_carrier_date = NULLIF(@carrier, ''),
    order_delivered_customer_date = NULLIF(@delivered, '');

-- 1.3 Order items
CREATE TABLE olist_order_items_dataset (
    order_id VARCHAR(50),
    order_item_id INT,
    product_id VARCHAR(50),
    seller_id VARCHAR(50),
    shipping_limit_date DATETIME,
    price DECIMAL(10,2),
    freight_value DECIMAL(10,2)
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_order_items_dataset.csv'
INTO TABLE olist_order_items_dataset
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- 1.4 Products (blank numbers become NULL)
CREATE TABLE olist_products_dataset (
    product_id VARCHAR(50),
    product_category_name VARCHAR(100),
    product_name_lenght INT,
    product_description_lenght INT,
    product_photos_qty INT,
    product_weight_g INT,
    product_length_cm INT,
    product_height_cm INT,
    product_width_cm INT
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_products_dataset.csv'
INTO TABLE olist_products_dataset
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(product_id, product_category_name, @name_len, @desc_len, @photos, @weight, @length, @height, @width)
SET product_name_lenght = NULLIF(@name_len, ''),
    product_description_lenght = NULLIF(@desc_len, ''),
    product_photos_qty = NULLIF(@photos, ''),
    product_weight_g = NULLIF(@weight, ''),
    product_length_cm = NULLIF(@length, ''),
    product_height_cm = NULLIF(@height, ''),
    product_width_cm = NULLIF(@width, '');

-- 1.5 Category translation: imported with the Import Wizard.
-- If the first column name has strange characters, fix it with:
-- ALTER TABLE product_category_name_translation
-- RENAME COLUMN `ï»¿product_category_name` TO product_category_name;

-- 1.6 Reviews  (NEW)
CREATE TABLE olist_order_reviews_dataset (
    review_id VARCHAR(50),
    order_id VARCHAR(50),
    review_score INT,
    review_comment_title VARCHAR(255),
    review_comment_message TEXT,
    review_creation_date DATETIME,
    review_answer_timestamp DATETIME
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_order_reviews_dataset.csv'
INTO TABLE olist_order_reviews_dataset
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- 1.7 Sellers  (NEW)
CREATE TABLE olist_sellers_dataset (
    seller_id VARCHAR(50),
    seller_zip_code_prefix INT,
    seller_city VARCHAR(100),
    seller_state CHAR(2)
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_sellers_dataset.csv'
INTO TABLE olist_sellers_dataset
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- 1.8 Payments  (NEW)
CREATE TABLE olist_order_payments_dataset (
    order_id VARCHAR(50),
    payment_sequential INT,
    payment_type VARCHAR(30),
    payment_installments INT,
    payment_value DECIMAL(10,2)
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_order_payments_dataset.csv'
INTO TABLE olist_order_payments_dataset
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- 1.9 Row-count checks (expected values in the comments)
SELECT COUNT(*) FROM olist_customers_dataset;        -- 99441
SELECT COUNT(*) FROM olist_orders_dataset;           -- 99441
SELECT COUNT(*) FROM olist_order_items_dataset;      -- 112650
SELECT COUNT(*) FROM olist_products_dataset;         -- 32951
SELECT COUNT(*) FROM product_category_name_translation; -- 71
SELECT COUNT(*) FROM olist_order_reviews_dataset;    -- about 99,000 (close is fine)
SELECT COUNT(*) FROM olist_sellers_dataset;          -- 3095
SELECT COUNT(*) FROM olist_order_payments_dataset;   -- 103886

-- =====================================================================
-- PART 2: ANALYSIS
-- =====================================================================

-- ---------------------------------------------------------------------
-- SECTION A. GROWTH AND MARKET: Is the business healthy and where is it?
-- ---------------------------------------------------------------------

-- Q1. Where do our customers come from? (orders per state)
SELECT c.customer_state,
       COUNT(*) AS total_orders
FROM olist_orders_dataset o
JOIN olist_customers_dataset c
  ON o.customer_id = c.customer_id
GROUP BY c.customer_state
ORDER BY total_orders DESC;

-- Q2. How concentrated is the business? (share of all orders, top 5 states)
SELECT c.customer_state,
       COUNT(*) AS total_orders,
       ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM olist_orders_dataset), 2) AS pct_of_all_orders
FROM olist_orders_dataset o
JOIN olist_customers_dataset c
  ON o.customer_id = c.customer_id
GROUP BY c.customer_state
ORDER BY total_orders DESC
LIMIT 5;

-- Q3. How did orders and revenue change month by month?
--     (CTE + window function LAG for month-on-month growth)
WITH monthly AS (
    SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
           COUNT(DISTINCT o.order_id) AS orders,
           ROUND(SUM(oi.price), 2) AS revenue
    FROM olist_orders_dataset o
    JOIN olist_order_items_dataset oi
      ON o.order_id = oi.order_id
    WHERE o.order_status <> 'canceled'
    GROUP BY order_month
)
SELECT order_month,
       orders,
       revenue,
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY order_month))
             / LAG(revenue) OVER (ORDER BY order_month), 1) AS revenue_growth_pct
FROM monthly
ORDER BY order_month;

-- Q4. What is the average order value (AOV) in each state?
SELECT c.customer_state,
       COUNT(DISTINCT o.order_id) AS orders,
       ROUND(SUM(oi.price) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value
FROM olist_orders_dataset o
JOIN olist_order_items_dataset oi
  ON o.order_id = oi.order_id
JOIN olist_customers_dataset c
  ON o.customer_id = c.customer_id
GROUP BY c.customer_state
ORDER BY avg_order_value DESC;

-- Q5. What happens to our orders? (order status mix)
--     Try writing this yourself first, then compare.
SELECT order_status,
       COUNT(*) AS orders,
       ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM olist_orders_dataset), 2) AS pct
FROM olist_orders_dataset
GROUP BY order_status
ORDER BY orders DESC;

-- ---------------------------------------------------------------------
-- SECTION B. CUSTOMERS: Do customers come back?
-- Note: customer_id changes with every order. customer_unique_id is the
-- real person, so repeat-buyer questions must use customer_unique_id.
-- ---------------------------------------------------------------------

-- Q6. What percentage of customers buy more than once?
SELECT COUNT(*) AS total_customers,
       SUM(CASE WHEN order_count > 1 THEN 1 ELSE 0 END) AS repeat_customers,
       ROUND(100 * SUM(CASE WHEN order_count > 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS repeat_pct
FROM (
    SELECT c.customer_unique_id,
           COUNT(DISTINCT o.order_id) AS order_count
    FROM olist_orders_dataset o
    JOIN olist_customers_dataset c
      ON o.customer_id = c.customer_id
    WHERE o.order_status <> 'canceled'
    GROUP BY c.customer_unique_id
) AS per_customer;

-- Q7. Customer segmentation (a simple RFM: Recency, Frequency, Monetary)
--     Recency  = days since last purchase (vs the newest order in the data)
--     Frequency= number of orders
--     Monetary = total spend
WITH customer_summary AS (
    SELECT c.customer_unique_id,
           DATEDIFF((SELECT MAX(order_purchase_timestamp) FROM olist_orders_dataset),
                    MAX(o.order_purchase_timestamp)) AS recency_days,
           COUNT(DISTINCT o.order_id) AS frequency,
           SUM(oi.price) AS monetary
    FROM olist_orders_dataset o
    JOIN olist_customers_dataset c
      ON o.customer_id = c.customer_id
    JOIN olist_order_items_dataset oi
      ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
segmented AS (
    SELECT *,
           CASE
               WHEN frequency >= 2 AND recency_days <= 180 THEN '1. Loyal (repeat, recent)'
               WHEN frequency >= 2                         THEN '2. Repeat but lapsing'
               WHEN recency_days <= 90                     THEN '3. New and recent'
               ELSE                                             '4. One-time and lapsed'
           END AS segment
    FROM customer_summary
)
SELECT segment,
       COUNT(*) AS customers,
       ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM segmented), 1) AS pct_of_customers,
       ROUND(SUM(monetary), 2) AS revenue,
       ROUND(AVG(monetary), 2) AS avg_spend
FROM segmented
GROUP BY segment
ORDER BY segment;

-- ---------------------------------------------------------------------
-- SECTION C. OPERATIONS: Are we delivering well, and does it matter?
-- "Late" = delivered after the estimated delivery date.
-- ---------------------------------------------------------------------

-- Q8. What percentage of delivered orders arrive late?
SELECT COUNT(*) AS delivered_orders,
       SUM(order_delivered_customer_date > order_estimated_delivery_date) AS late_orders,
       ROUND(100 * SUM(order_delivered_customer_date > order_estimated_delivery_date) / COUNT(*), 2) AS late_pct
FROM olist_orders_dataset
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;

-- Q9. Which states have the worst delivery performance?
SELECT c.customer_state,
       COUNT(*) AS delivered_orders,
       ROUND(100 * SUM(o.order_delivered_customer_date > o.order_estimated_delivery_date) / COUNT(*), 2) AS late_pct,
       ROUND(AVG(DATEDIFF(o.order_delivered_customer_date, o.order_purchase_timestamp)), 1) AS avg_delivery_days
FROM olist_orders_dataset o
JOIN olist_customers_dataset c
  ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
ORDER BY late_pct DESC;

-- Q10. THE KEY QUESTION: Do late deliveries lead to worse reviews?
SELECT CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
            THEN 'Late' ELSE 'On time' END AS delivery_status,
       COUNT(*) AS reviewed_orders,
       ROUND(AVG(r.review_score), 2) AS avg_review_score,
       ROUND(100 * SUM(r.review_score <= 2) / COUNT(*), 1) AS pct_1_or_2_stars
FROM olist_orders_dataset o
JOIN olist_order_reviews_dataset r
  ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY delivery_status
ORDER BY avg_review_score DESC;

-- Q11. How happy are customers overall? (review score distribution)
SELECT review_score,
       COUNT(*) AS reviews,
       ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM olist_order_reviews_dataset), 1) AS pct
FROM olist_order_reviews_dataset
GROUP BY review_score
ORDER BY review_score;

-- ---------------------------------------------------------------------
-- SECTION D. PRODUCTS AND SELLERS: Where does the money come from?
-- ---------------------------------------------------------------------

-- Q12. Which categories sell the MOST units?
SELECT t.product_category_name_english AS category,
       COUNT(*) AS items_sold,
       ROUND(SUM(oi.price), 2) AS revenue
FROM olist_order_items_dataset oi
JOIN olist_products_dataset p
  ON oi.product_id = p.product_id
JOIN product_category_name_translation t
  ON p.product_category_name = t.product_category_name
GROUP BY t.product_category_name_english
ORDER BY items_sold DESC
LIMIT 10;

-- Q13. Which categories earn the MOST money? (with average price)
SELECT t.product_category_name_english AS category,
       COUNT(*) AS items_sold,
       ROUND(SUM(oi.price), 2) AS revenue,
       ROUND(AVG(oi.price), 2) AS avg_price
FROM olist_order_items_dataset oi
JOIN olist_products_dataset p
  ON oi.product_id = p.product_id
JOIN product_category_name_translation t
  ON p.product_category_name = t.product_category_name
GROUP BY t.product_category_name_english
ORDER BY revenue DESC
LIMIT 10;

-- Q14. Which categories sell the LEAST units?
SELECT t.product_category_name_english AS category,
       COUNT(*) AS items_sold,
       ROUND(SUM(oi.price), 2) AS revenue,
       ROUND(AVG(oi.price), 2) AS avg_price
FROM olist_order_items_dataset oi
JOIN olist_products_dataset p
  ON oi.product_id = p.product_id
JOIN product_category_name_translation t
  ON p.product_category_name = t.product_category_name
GROUP BY t.product_category_name_english
ORDER BY items_sold ASC
LIMIT 10;

-- Q15. Pareto (80/20): how much revenue do the top categories bring?
--      Window functions give each category's share and the running total.
WITH category_revenue AS (
    SELECT t.product_category_name_english AS category,
           SUM(oi.price) AS revenue
    FROM olist_order_items_dataset oi
    JOIN olist_products_dataset p
      ON oi.product_id = p.product_id
    JOIN product_category_name_translation t
      ON p.product_category_name = t.product_category_name
    GROUP BY t.product_category_name_english
)
SELECT category,
       ROUND(revenue, 2) AS revenue,
       ROUND(100 * revenue / SUM(revenue) OVER (), 2) AS pct_of_revenue,
       ROUND(100 * SUM(revenue) OVER (ORDER BY revenue DESC) / SUM(revenue) OVER (), 2) AS cumulative_pct
FROM category_revenue
ORDER BY revenue DESC;

-- Q16. What is the best-selling category in each state? (ROW_NUMBER)
WITH state_category AS (
    SELECT c.customer_state,
           t.product_category_name_english AS category,
           COUNT(*) AS items_sold
    FROM olist_order_items_dataset oi
    JOIN olist_orders_dataset o
      ON oi.order_id = o.order_id
    JOIN olist_customers_dataset c
      ON o.customer_id = c.customer_id
    JOIN olist_products_dataset p
      ON oi.product_id = p.product_id
    JOIN product_category_name_translation t
      ON p.product_category_name = t.product_category_name
    GROUP BY c.customer_state, t.product_category_name_english
),
ranked AS (
    SELECT customer_state, category, items_sold,
           ROW_NUMBER() OVER (PARTITION BY customer_state ORDER BY items_sold DESC) AS rn
    FROM state_category
)
SELECT customer_state, category, items_sold
FROM ranked
WHERE rn = 1
ORDER BY items_sold DESC;

-- Q17. Which established sellers have the worst reviews?
--      (HAVING keeps only sellers with at least 30 orders)
SELECT oi.seller_id,
       s.seller_state,
       COUNT(DISTINCT oi.order_id) AS orders,
       ROUND(SUM(oi.price), 2) AS revenue,
       ROUND(AVG(r.review_score), 2) AS avg_review_score
FROM olist_order_items_dataset oi
JOIN olist_sellers_dataset s
  ON oi.seller_id = s.seller_id
JOIN olist_order_reviews_dataset r
  ON oi.order_id = r.order_id
GROUP BY oi.seller_id, s.seller_state
HAVING COUNT(DISTINCT oi.order_id) >= 30
ORDER BY avg_review_score ASC
LIMIT 10;

-- Q18. Where does shipping cost hurt the most? (freight as % of price)
SELECT c.customer_state,
       ROUND(AVG(oi.price), 2) AS avg_price,
       ROUND(AVG(oi.freight_value), 2) AS avg_freight,
       ROUND(100 * SUM(oi.freight_value) / SUM(oi.price), 1) AS freight_pct_of_price
FROM olist_order_items_dataset oi
JOIN olist_orders_dataset o
  ON oi.order_id = o.order_id
JOIN olist_customers_dataset c
  ON o.customer_id = c.customer_id
GROUP BY c.customer_state
ORDER BY freight_pct_of_price DESC;

-- ---------------------------------------------------------------------
-- SECTION E. PAYMENTS: How do customers pay?
-- ---------------------------------------------------------------------

-- Q19. Which payment types are used most?
SELECT payment_type,
       COUNT(DISTINCT order_id) AS orders,
       ROUND(100 * COUNT(DISTINCT order_id) /
             (SELECT COUNT(DISTINCT order_id) FROM olist_order_payments_dataset), 2) AS pct_of_orders,
       ROUND(AVG(payment_value), 2) AS avg_payment
FROM olist_order_payments_dataset
GROUP BY payment_type
ORDER BY orders DESC;

-- Q20. Do customers who pay in installments spend more? (credit cards only)
SELECT CASE WHEN payment_installments = 1 THEN '1. Paid at once'
            WHEN payment_installments <= 5 THEN '2. Two to five installments'
            ELSE '3. Six or more installments' END AS installment_group,
       COUNT(*) AS payments,
       ROUND(AVG(payment_value), 2) AS avg_payment_value
FROM olist_order_payments_dataset
WHERE payment_type = 'credit_card'
GROUP BY installment_group
ORDER BY installment_group;
