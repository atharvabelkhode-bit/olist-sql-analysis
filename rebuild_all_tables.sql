-- =====================================================================
-- REBUILD ALL TABLES (safe to run any number of times)
-- Empties each table first, then loads it once, so no duplicates.
-- HOW TO RUN: File > Open SQL Script, then click the lightning bolt ONCE
-- with nothing selected. The LAST result tab shows a check table.
--
-- These 7 CSV files must be inside:
--   C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/
-- olist_customers_dataset.csv, olist_orders_dataset.csv,
-- olist_order_items_dataset.csv, olist_products_dataset.csv,
-- olist_order_reviews_dataset.csv, olist_sellers_dataset.csv,
-- olist_order_payments_dataset.csv
-- =====================================================================

CREATE DATABASE IF NOT EXISTS olist;
USE olist;

-- ---------- 1. Customers ----------
CREATE TABLE IF NOT EXISTS olist_customers_dataset (
    customer_id VARCHAR(50),
    customer_unique_id VARCHAR(50),
    customer_zip_code_prefix INT,
    customer_city VARCHAR(100),
    customer_state CHAR(2)
);
TRUNCATE TABLE olist_customers_dataset;
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_customers_dataset.csv'
INTO TABLE olist_customers_dataset
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- ---------- 2. Orders ----------
CREATE TABLE IF NOT EXISTS olist_orders_dataset (
    order_id VARCHAR(50),
    customer_id VARCHAR(50),
    order_status VARCHAR(20),
    order_purchase_timestamp DATETIME,
    order_approved_at DATETIME,
    order_delivered_carrier_date DATETIME,
    order_delivered_customer_date DATETIME,
    order_estimated_delivery_date DATETIME
);
TRUNCATE TABLE olist_orders_dataset;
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

-- ---------- 3. Order items ----------
CREATE TABLE IF NOT EXISTS olist_order_items_dataset (
    order_id VARCHAR(50),
    order_item_id INT,
    product_id VARCHAR(50),
    seller_id VARCHAR(50),
    shipping_limit_date DATETIME,
    price DECIMAL(10,2),
    freight_value DECIMAL(10,2)
);
TRUNCATE TABLE olist_order_items_dataset;
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_order_items_dataset.csv'
INTO TABLE olist_order_items_dataset
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- ---------- 4. Products ----------
CREATE TABLE IF NOT EXISTS olist_products_dataset (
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
TRUNCATE TABLE olist_products_dataset;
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

-- ---------- 5. Reviews ----------
CREATE TABLE IF NOT EXISTS olist_order_reviews_dataset (
    review_id VARCHAR(50),
    order_id VARCHAR(50),
    review_score INT,
    review_comment_title VARCHAR(255),
    review_comment_message TEXT,
    review_creation_date DATETIME,
    review_answer_timestamp DATETIME
);
TRUNCATE TABLE olist_order_reviews_dataset;
-- ESCAPED BY '' is required (comments contain backslashes).
-- About 1000 harmless '\r' warnings are normal here.
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_order_reviews_dataset.csv'
INTO TABLE olist_order_reviews_dataset
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- ---------- 6. Sellers ----------
CREATE TABLE IF NOT EXISTS olist_sellers_dataset (
    seller_id VARCHAR(50),
    seller_zip_code_prefix INT,
    seller_city VARCHAR(100),
    seller_state CHAR(2)
);
TRUNCATE TABLE olist_sellers_dataset;
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_sellers_dataset.csv'
INTO TABLE olist_sellers_dataset
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- ---------- 7. Payments ----------
CREATE TABLE IF NOT EXISTS olist_order_payments_dataset (
    order_id VARCHAR(50),
    payment_sequential INT,
    payment_type VARCHAR(30),
    payment_installments INT,
    payment_value DECIMAL(10,2)
);
TRUNCATE TABLE olist_order_payments_dataset;
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_order_payments_dataset.csv'
INTO TABLE olist_order_payments_dataset
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- =====================================================================
-- FINAL CHECK: every row in the last result tab should say OK
-- =====================================================================
SELECT 'customers' AS table_name, COUNT(*) AS row_count, 99441 AS expected,
       CASE WHEN COUNT(*) = 99441 THEN 'OK' ELSE 'CHECK' END AS status
FROM olist_customers_dataset
UNION ALL
SELECT 'orders', COUNT(*), 99441, CASE WHEN COUNT(*) = 99441 THEN 'OK' ELSE 'CHECK' END
FROM olist_orders_dataset
UNION ALL
SELECT 'order_items', COUNT(*), 112650, CASE WHEN COUNT(*) = 112650 THEN 'OK' ELSE 'CHECK' END
FROM olist_order_items_dataset
UNION ALL
SELECT 'products', COUNT(*), 32951, CASE WHEN COUNT(*) = 32951 THEN 'OK' ELSE 'CHECK' END
FROM olist_products_dataset
UNION ALL
SELECT 'reviews', COUNT(*), 99224, CASE WHEN COUNT(*) = 99224 THEN 'OK' ELSE 'CHECK' END
FROM olist_order_reviews_dataset
UNION ALL
SELECT 'sellers', COUNT(*), 3095, CASE WHEN COUNT(*) = 3095 THEN 'OK' ELSE 'CHECK' END
FROM olist_sellers_dataset
UNION ALL
SELECT 'payments', COUNT(*), 103886, CASE WHEN COUNT(*) = 103886 THEN 'OK' ELSE 'CHECK' END
FROM olist_order_payments_dataset
UNION ALL
SELECT 'category_translation', COUNT(*), 71, CASE WHEN COUNT(*) = 71 THEN 'OK' ELSE 'CHECK' END
FROM product_category_name_translation;
