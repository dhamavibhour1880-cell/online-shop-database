-- =====================================================================
-- File 4: changing data (insert / update / delete / transaction), then
-- tests that must fail. Run the whole file with the lightning bolt.
-- If Workbench complains about "safe update mode", run:  SET SQL_SAFE_UPDATES = 0;
-- =====================================================================
USE shop;
SET SQL_SAFE_UPDATES = 0;

-- ===== PART A: CHANGING DATA =====

SELECT 'A1. INSERT: a new customer with an address places an order (one transaction)' AS step;
START TRANSACTION;
INSERT INTO customer (first_name, last_name, email, phone)
VALUES ('Hannah', 'Fischer', 'hannah.fischer@example.com', '+49 30 5550123');
SET @cid = LAST_INSERT_ID();
INSERT INTO address (customer_id, street, city, postal_code, address_type)
VALUES (@cid, 'Oranienstraße 18', 'Berlin', '10999', 'shipping');
SET @aid = LAST_INSERT_ID();
INSERT INTO orders (customer_id, shipping_address_id) VALUES (@cid, @aid);
SET @oid = LAST_INSERT_ID();
INSERT INTO order_item (order_id, product_id, quantity) VALUES (@oid, 5, 1), (@oid, 9, 1);
COMMIT;
SELECT * FROM v_order_summary WHERE order_id = @oid;

SELECT 'A2. UPDATE: raise headphone prices by 10 percent' AS step;
UPDATE product SET price = ROUND(price * 1.10, 2) WHERE sku = 'HDP-001';
SELECT name, price AS new_price FROM product WHERE sku = 'HDP-001';

SELECT 'A2b. Old orders keep the price paid at the time (order 2)' AS step;
SELECT oi.order_id, p.name, oi.unit_price AS price_paid, p.price AS price_today
FROM order_item oi JOIN product p ON p.product_id = oi.product_id
WHERE oi.order_id = 2 AND p.sku = 'HDP-001';

SELECT 'A3. UPDATE: order 19 is paid, so record the payment and change the status' AS step;
INSERT INTO payment (order_id, amount, method, status)
SELECT order_id, total_amount, 'klarna', 'completed' FROM orders WHERE order_id = 19;
UPDATE orders SET status = 'paid' WHERE order_id = 19;
SELECT o.order_id, o.status, p.amount, p.method, p.status AS payment_status
FROM orders o JOIN payment p ON p.order_id = o.order_id WHERE o.order_id = 19;

SELECT 'A4a. Cancel order 17: stock of the dumbbell set BEFORE' AS step;
SELECT name, stock FROM product WHERE sku = 'SPT-002';
UPDATE orders SET status = 'cancelled' WHERE order_id = 17;
SELECT 'A4b. Stock AFTER (trigger 2 returned the item)' AS step;
SELECT name, stock FROM product WHERE sku = 'SPT-002';
SELECT 'A4c. The stock log recorded both movements' AS step;
SELECT l.log_id, p.name, l.change_qty, l.reason, l.order_id
FROM inventory_log l JOIN product p ON p.product_id = l.product_id
WHERE l.order_id = 17 ORDER BY l.log_id;

SELECT 'A5. DELETE: remove the inactive customer who never ordered (address follows)' AS step;
SELECT COUNT(*) AS addresses_before FROM address WHERE customer_id = 12;
DELETE FROM customer WHERE customer_id = 12;
SELECT COUNT(*) AS addresses_after FROM address WHERE customer_id = 12;

SELECT 'A6. TRANSACTION: delete a payment, look, then undo with ROLLBACK' AS step;
START TRANSACTION;
DELETE FROM payment WHERE order_id = 1;
SELECT COUNT(*) AS payments_inside_transaction FROM payment;
ROLLBACK;
SELECT COUNT(*) AS payments_after_rollback FROM payment;

-- ===== PART B: TESTS THAT MUST FAIL =====
-- A small helper runs each wrong action, catches the database's error and records it,
-- so that all ten tests can run in one go and be shown in one table.

SELECT 'Stock before the tests' AS step;
SELECT sku, stock FROM product WHERE sku IN ('LAP-001', 'SPT-002');

DROP TABLE IF EXISTS test_results;
CREATE TABLE test_results (
    test_no VARCHAR(5), wrong_action VARCHAR(80), outcome VARCHAR(10), database_message VARCHAR(255)
);
DROP PROCEDURE IF EXISTS run_test;
DELIMITER //
CREATE PROCEDURE run_test(IN p_no VARCHAR(5), IN p_action VARCHAR(80), IN p_sql TEXT)
BEGIN
    DECLARE v_outcome VARCHAR(10)  DEFAULT 'ACCEPTED';
    DECLARE v_msg     VARCHAR(255) DEFAULT 'The wrong action was NOT refused';
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
        SET v_outcome = 'REFUSED';
    END;
    SET @test_sql = p_sql;
    PREPARE stmt FROM @test_sql;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
    INSERT INTO test_results VALUES (p_no, p_action, v_outcome, v_msg);
END//
DELIMITER ;

START TRANSACTION;
CALL run_test('T1',  'Add a customer with an existing email',
     "INSERT INTO customer (first_name, last_name, email) VALUES ('X','Y','anna.mueller@example.com')");
CALL run_test('T2',  'Use an email without @',
     "INSERT INTO customer (first_name, last_name, email) VALUES ('X','Y','not-an-email')");
CALL run_test('T3',  'Set a negative price',
     "UPDATE product SET price = -5 WHERE product_id = 1");
CALL run_test('T4',  'Set order status to teleported',
     "UPDATE orders SET status = 'teleported' WHERE order_id = 1");
CALL run_test('T5',  'Create an order for customer 999',
     "INSERT INTO orders (customer_id, shipping_address_id) VALUES (999, 1)");
CALL run_test('T6',  "Ship to another customer's address",
     "INSERT INTO orders (customer_id, shipping_address_id) VALUES (1, 2)");
CALL run_test('T7',  'Delete a customer who has orders',
     "DELETE FROM customer WHERE customer_id = 1");
CALL run_test('T8',  'Same product twice in one order',
     "INSERT INTO order_item (order_id, product_id, quantity) VALUES (1, 1, 1)");
CALL run_test('T9',  'Give a rating of 6',
     "INSERT INTO review (product_id, customer_id, rating) VALUES (1, 2, 6)");
CALL run_test('T10', 'Buy 50 dumbbell sets when only a few are left',
     "INSERT INTO order_item (order_id, product_id, quantity) VALUES (19, 11, 50)");

SELECT * FROM test_results ORDER BY CAST(SUBSTRING(test_no, 2) AS UNSIGNED);

ROLLBACK;

SELECT 'Stock after the tests: unchanged, so refused actions leave no damage' AS step;
SELECT sku, stock FROM product WHERE sku IN ('LAP-001', 'SPT-002');

DROP TABLE test_results;
DROP PROCEDURE run_test;
