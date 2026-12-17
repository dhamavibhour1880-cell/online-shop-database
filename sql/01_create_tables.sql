-- =====================================================================
-- Online Shop Database  |  MySQL 8.0 (run in MySQL Workbench)
-- File 1: tables, constraints, indexes, triggers and views
-- How to run: File > Open SQL Script, then click the lightning bolt (execute all).
-- =====================================================================

DROP DATABASE IF EXISTS shop;
CREATE DATABASE shop;
USE shop;

-- 1. People who buy
CREATE TABLE customer (
    customer_id   INT          AUTO_INCREMENT PRIMARY KEY,
    first_name    VARCHAR(50)  NOT NULL,
    last_name     VARCHAR(50)  NOT NULL,
    email         VARCHAR(100) NOT NULL UNIQUE,
    phone         VARCHAR(25),
    registered_on DATE         NOT NULL DEFAULT (CURRENT_DATE),
    is_active     BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT chk_email CHECK (email LIKE '%_@_%._%')
);

-- 2. Addresses (a customer can have several)
CREATE TABLE address (
    address_id   INT          AUTO_INCREMENT PRIMARY KEY,
    customer_id  INT          NOT NULL,
    street       VARCHAR(100) NOT NULL,
    city         VARCHAR(50)  NOT NULL,
    postal_code  VARCHAR(12)  NOT NULL,
    country      VARCHAR(50)  NOT NULL DEFAULT 'Germany',
    address_type VARCHAR(10)  NOT NULL CHECK (address_type IN ('billing','shipping')),
    UNIQUE (address_id, customer_id),   -- lets orders prove an address belongs to the buyer
    FOREIGN KEY (customer_id) REFERENCES customer(customer_id) ON DELETE CASCADE
);

-- 3. Product groups
CREATE TABLE category (
    category_id INT         AUTO_INCREMENT PRIMARY KEY,
    name        VARCHAR(50) NOT NULL UNIQUE
);

-- 4. Companies that supply products
CREATE TABLE supplier (
    supplier_id   INT          AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(80)  NOT NULL UNIQUE,
    contact_email VARCHAR(100) NOT NULL,
    country       VARCHAR(50)  NOT NULL
);

-- 5. Items for sale
CREATE TABLE product (
    product_id    INT           AUTO_INCREMENT PRIMARY KEY,
    sku           VARCHAR(15)   NOT NULL UNIQUE,
    name          VARCHAR(100)  NOT NULL,
    category_id   INT           NOT NULL,
    supplier_id   INT           NOT NULL,
    price         DECIMAL(10,2) NOT NULL CHECK (price > 0),
    stock         INT           NOT NULL DEFAULT 0 CHECK (stock >= 0),
    reorder_level INT           NOT NULL DEFAULT 10 CHECK (reorder_level >= 0),
    FOREIGN KEY (category_id) REFERENCES category(category_id),
    FOREIGN KEY (supplier_id) REFERENCES supplier(supplier_id)
);

-- 6. One row per purchase
CREATE TABLE orders (
    order_id            INT           AUTO_INCREMENT PRIMARY KEY,
    customer_id         INT           NOT NULL,
    shipping_address_id INT           NOT NULL,
    order_date          DATE          NOT NULL DEFAULT (CURRENT_DATE),
    status              VARCHAR(10)   NOT NULL DEFAULT 'pending'
                        CHECK (status IN ('pending','paid','shipped','delivered','cancelled')),
    total_amount        DECIMAL(12,2) NOT NULL DEFAULT 0 CHECK (total_amount >= 0),
    FOREIGN KEY (customer_id) REFERENCES customer(customer_id) ON DELETE RESTRICT,
    FOREIGN KEY (shipping_address_id, customer_id) REFERENCES address (address_id, customer_id)
);

-- 7. Products inside an order (links orders and products: many-to-many)
CREATE TABLE order_item (
    order_id   INT           NOT NULL,
    product_id INT           NOT NULL,
    quantity   INT           NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
    PRIMARY KEY (order_id, product_id),
    FOREIGN KEY (order_id)   REFERENCES orders(order_id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES product(product_id)
);

-- 8. Payment attempts for an order
CREATE TABLE payment (
    payment_id INT           AUTO_INCREMENT PRIMARY KEY,
    order_id   INT           NOT NULL,
    amount     DECIMAL(12,2) NOT NULL CHECK (amount > 0),
    method     VARCHAR(15)   NOT NULL CHECK (method IN ('card','paypal','bank_transfer','klarna')),
    status     VARCHAR(10)   NOT NULL DEFAULT 'pending'
               CHECK (status IN ('pending','completed','failed','refunded')),
    paid_on    DATE          NOT NULL DEFAULT (CURRENT_DATE),
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE
);

-- 9. Customer ratings
CREATE TABLE review (
    review_id   INT      AUTO_INCREMENT PRIMARY KEY,
    product_id  INT      NOT NULL,
    customer_id INT      NOT NULL,
    rating      SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment     TEXT,
    created_on  DATE     NOT NULL DEFAULT (CURRENT_DATE),
    UNIQUE (product_id, customer_id),          -- one review per customer and product
    FOREIGN KEY (product_id)  REFERENCES product(product_id)   ON DELETE CASCADE,
    FOREIGN KEY (customer_id) REFERENCES customer(customer_id) ON DELETE CASCADE
);

-- 10. History of every stock change (filled by triggers)
CREATE TABLE inventory_log (
    log_id     INT         AUTO_INCREMENT PRIMARY KEY,
    product_id INT         NOT NULL,
    change_qty INT         NOT NULL,
    reason     VARCHAR(20) NOT NULL,
    order_id   INT         NULL,
    logged_at  TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES product(product_id) ON DELETE CASCADE,
    FOREIGN KEY (order_id)   REFERENCES orders(order_id)    ON DELETE SET NULL
);

-- Indexes on columns used to join or filter often
CREATE INDEX idx_address_customer ON address(customer_id);
CREATE INDEX idx_orders_customer  ON orders(customer_id);
CREATE INDEX idx_orders_date      ON orders(order_date);
CREATE INDEX idx_item_product     ON order_item(product_id);
CREATE INDEX idx_product_category ON product(category_id);
CREATE INDEX idx_product_supplier ON product(supplier_id);
CREATE INDEX idx_payment_order    ON payment(order_id);
CREATE INDEX idx_review_product   ON review(product_id);

-- Trigger 1: runs before a product is added to an order.
-- It copies the current price, refuses the sale if stock is too low, reduces the
-- stock, updates the order total and writes the stock log.
DELIMITER //
CREATE TRIGGER trg_add_order_item
BEFORE INSERT ON order_item
FOR EACH ROW
BEGIN
    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_msg   VARCHAR(200);

    SELECT stock, price INTO v_stock, v_price
    FROM product WHERE product_id = NEW.product_id FOR UPDATE;

    IF NEW.unit_price IS NULL THEN
        SET NEW.unit_price = v_price;
    END IF;

    IF v_stock < NEW.quantity THEN
        SET v_msg = CONCAT('Not enough stock for product ', NEW.product_id,
                           ': wanted ', NEW.quantity, ', have ', v_stock);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    END IF;

    UPDATE product SET stock = stock - NEW.quantity WHERE product_id = NEW.product_id;
    UPDATE orders  SET total_amount = total_amount + NEW.quantity * NEW.unit_price
                   WHERE order_id = NEW.order_id;
    INSERT INTO inventory_log (product_id, change_qty, reason, order_id)
    VALUES (NEW.product_id, -NEW.quantity, 'order_placed', NEW.order_id);
END//
DELIMITER ;

-- Trigger 2: when an order becomes 'cancelled', return its goods to stock.
DELIMITER //
CREATE TRIGGER trg_cancel_order
AFTER UPDATE ON orders
FOR EACH ROW
BEGIN
    IF NEW.status = 'cancelled' AND OLD.status <> 'cancelled' THEN
        UPDATE product p JOIN order_item oi ON oi.product_id = p.product_id
        SET p.stock = p.stock + oi.quantity
        WHERE oi.order_id = NEW.order_id;

        INSERT INTO inventory_log (product_id, change_qty, reason, order_id)
        SELECT product_id, quantity, 'order_cancelled', NEW.order_id
        FROM order_item WHERE order_id = NEW.order_id;
    END IF;
END//
DELIMITER ;

-- Views: saved queries that behave like tables
CREATE VIEW v_order_summary AS
SELECT o.order_id, CONCAT(c.first_name, ' ', c.last_name) AS customer,
       o.order_date, o.status, o.total_amount
FROM orders o JOIN customer c ON c.customer_id = o.customer_id;

CREATE VIEW v_product_sales AS          -- cancelled orders are not counted as sales
SELECT p.product_id, p.name AS product, c.name AS category,
       COALESCE(SUM(x.quantity), 0)                AS units_sold,
       COALESCE(SUM(x.quantity * x.unit_price), 0) AS revenue
FROM product p
JOIN category c ON c.category_id = p.category_id
LEFT JOIN (SELECT oi.order_id, oi.product_id, oi.quantity, oi.unit_price
           FROM order_item oi
           JOIN orders o ON o.order_id = oi.order_id AND o.status <> 'cancelled') x
       ON x.product_id = p.product_id
GROUP BY p.product_id, p.name, c.name;

CREATE VIEW v_low_stock AS              -- products to reorder, with supplier contact
SELECT p.product_id, p.sku, p.name, p.stock, p.reorder_level,
       s.name AS supplier, s.contact_email
FROM product p JOIN supplier s ON s.supplier_id = p.supplier_id
WHERE p.stock <= p.reorder_level;
