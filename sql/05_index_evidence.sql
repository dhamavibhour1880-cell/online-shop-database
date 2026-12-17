-- =====================================================================
-- File 5: evidence for the index decisions (MySQL 8.0.18 or newer).
-- Three experiments on generated copies of the real tables (200,000 orders,
-- 600,000 order lines). Each search runs three times without and three times
-- with the index. The scratch tables are dropped at the end.
-- Reading the result: the first line of each EXPLAIN ANALYZE shows
-- "actual time=start..end" in milliseconds; the end value is the time taken.
-- This file takes about 20 to 40 seconds to run.
-- =====================================================================
USE shop;
SET SESSION cte_max_recursion_depth = 1000000;
DROP TABLE IF EXISTS bench_item;
DROP TABLE IF EXISTS bench_orders;

CREATE TABLE bench_orders (
    order_id     INT AUTO_INCREMENT PRIMARY KEY,
    customer_id  INT NOT NULL,
    order_date   DATE NOT NULL,
    total_amount DECIMAL(12,2) NOT NULL
);
INSERT INTO bench_orders (customer_id, order_date, total_amount)
WITH RECURSIVE seq AS (SELECT 1 AS n UNION ALL SELECT n + 1 FROM seq WHERE n < 200000)
SELECT 1 + FLOOR(RAND(1) * 20000),                          -- 20,000 customers
       DATE_ADD('2025-01-01', INTERVAL FLOOR(RAND(2) * 700) DAY),   -- about 700 days
       ROUND(RAND(3) * 500, 2)
FROM seq;

CREATE TABLE bench_item (
    order_id   INT NOT NULL,
    product_id INT NOT NULL,
    quantity   INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL
);
INSERT INTO bench_item
SELECT o.order_id, 1 + FLOOR(RAND(4) * 500), 1 + FLOOR(RAND(5) * 5), ROUND(RAND(6) * 100, 2)
FROM bench_orders o
CROSS JOIN (SELECT 1 AS k UNION ALL SELECT 2 UNION ALL SELECT 3) t;   -- 600,000 order lines
ANALYZE TABLE bench_orders, bench_item;

-- ===== E1. All orders of one customer (index on orders.customer_id) =====
-- E1 WITHOUT index
EXPLAIN ANALYZE SELECT * FROM bench_orders WHERE customer_id = 777;
EXPLAIN ANALYZE SELECT * FROM bench_orders WHERE customer_id = 777;
EXPLAIN ANALYZE SELECT * FROM bench_orders WHERE customer_id = 777;
CREATE INDEX idx_bench_customer ON bench_orders(customer_id);
ANALYZE TABLE bench_orders;
-- E1 WITH index
EXPLAIN ANALYZE SELECT * FROM bench_orders WHERE customer_id = 777;
EXPLAIN ANALYZE SELECT * FROM bench_orders WHERE customer_id = 777;
EXPLAIN ANALYZE SELECT * FROM bench_orders WHERE customer_id = 777;

-- ===== E2. Units sold of one product (index on order_item.product_id) =====
-- E2 WITHOUT index
EXPLAIN ANALYZE SELECT SUM(quantity) FROM bench_item WHERE product_id = 42;
EXPLAIN ANALYZE SELECT SUM(quantity) FROM bench_item WHERE product_id = 42;
EXPLAIN ANALYZE SELECT SUM(quantity) FROM bench_item WHERE product_id = 42;
CREATE INDEX idx_bench_product ON bench_item(product_id);
ANALYZE TABLE bench_item;
-- E2 WITH index
EXPLAIN ANALYZE SELECT SUM(quantity) FROM bench_item WHERE product_id = 42;
EXPLAIN ANALYZE SELECT SUM(quantity) FROM bench_item WHERE product_id = 42;
EXPLAIN ANALYZE SELECT SUM(quantity) FROM bench_item WHERE product_id = 42;

-- ===== E3. Orders placed in one week (index on orders.order_date) =====
-- E3 WITHOUT index
EXPLAIN ANALYZE SELECT * FROM bench_orders WHERE order_date BETWEEN '2025-03-01' AND '2025-03-07';
EXPLAIN ANALYZE SELECT * FROM bench_orders WHERE order_date BETWEEN '2025-03-01' AND '2025-03-07';
EXPLAIN ANALYZE SELECT * FROM bench_orders WHERE order_date BETWEEN '2025-03-01' AND '2025-03-07';
CREATE INDEX idx_bench_date ON bench_orders(order_date);
ANALYZE TABLE bench_orders;
-- E3 WITH index
EXPLAIN ANALYZE SELECT * FROM bench_orders WHERE order_date BETWEEN '2025-03-01' AND '2025-03-07';
EXPLAIN ANALYZE SELECT * FROM bench_orders WHERE order_date BETWEEN '2025-03-01' AND '2025-03-07';
EXPLAIN ANALYZE SELECT * FROM bench_orders WHERE order_date BETWEEN '2025-03-01' AND '2025-03-07';

DROP TABLE bench_item;
DROP TABLE bench_orders;
