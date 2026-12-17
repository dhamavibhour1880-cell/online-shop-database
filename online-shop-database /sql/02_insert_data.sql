-- =====================================================================
-- File 2: sample data (invented). Order lines are inserted WITHOUT price or
-- totals: the trigger fills them in and writes the stock log.
-- =====================================================================
USE shop;

INSERT INTO category (name) VALUES ('Electronics'), ('Books'), ('Home'), ('Sports');

INSERT INTO supplier (name, contact_email, country) VALUES
 ('TechNova GmbH', 'sales@technova.example',  'Germany'),
 ('BookWorld Ltd', 'orders@bookworld.example', 'United Kingdom'),
 ('HomeEase GmbH', 'b2b@homeease.example',     'Germany'),
 ('FitGear Sp.',   'hello@fitgear.example',    'Poland'),
 ('SoundWave BV',  'trade@soundwave.example',  'Netherlands');

INSERT INTO customer (first_name, last_name, email, phone, registered_on, is_active) VALUES
 ('Anna',   'Müller',  'anna.mueller@example.com',  '+49 30 1111111',  '2026-01-02', TRUE),
 ('Lukas',  'Schmidt', 'lukas.schmidt@example.com', '+49 30 2222222',  '2026-01-10', TRUE),
 ('Priya',  'Sharma',  'priya.sharma@example.com',  '+49 151 3333333', '2026-01-20', TRUE),
 ('Mateo',  'Garcia',  'mateo.garcia@example.com',  '+49 160 4444444', '2026-02-01', TRUE),
 ('Sophie', 'Weber',   'sophie.weber@example.com',  NULL,              '2026-02-15', TRUE),
 ('Jonas',  'Becker',  'jonas.becker@example.com',  '+49 30 6666666',  '2026-03-01', TRUE),
 ('Elena',  'Rossi',   'elena.rossi@example.com',   '+49 170 7777777', '2026-03-12', TRUE),
 ('Tomasz', 'Nowak',   'tomasz.nowak@example.com',  NULL,              '2026-04-05', TRUE),
 ('Fatima', 'Khan',    'fatima.khan@example.com',   '+49 30 9999999',  '2026-04-20', TRUE),
 ('David',  'Wagner',  'david.wagner@example.com',  '+49 152 1010101', '2026-05-02', TRUE),
 ('Mia',    'Hoffmann','mia.hoffmann@example.com',  NULL,              '2026-05-20', TRUE),
 ('Oliver', 'Schulz',  'oliver.schulz@example.com', '+49 30 1212121',  '2026-06-10', FALSE);

-- addresses 1-12: one shipping address per customer; 13-15: billing addresses
INSERT INTO address (customer_id, street, city, postal_code, address_type) VALUES
 (1,'Torstraße 12','Berlin','10119','shipping'),      (2,'Kantstraße 45','Berlin','10625','shipping'),
 (3,'Warschauer Str. 8','Berlin','10243','shipping'), (4,'Leopoldstraße 77','Munich','80802','shipping'),
 (5,'Reeperbahn 21','Hamburg','20359','shipping'),    (6,'Hohenzollernring 5','Cologne','50672','shipping'),
 (7,'Zeil 90','Frankfurt','60313','shipping'),        (8,'Karl-Liebknecht-Str. 3','Leipzig','04107','shipping'),
 (9,'Königsallee 33','Düsseldorf','40212','shipping'),(10,'Prager Str. 14','Dresden','01069','shipping'),
 (11,'Schlossstraße 60','Stuttgart','70174','shipping'),(12,'Bahnhofstraße 2','Bremen','28195','shipping'),
 (1,'Torstraße 12','Berlin','10119','billing'),       (2,'Kantstraße 45','Berlin','10625','billing'),
 (3,'Warschauer Str. 8','Berlin','10243','billing');

INSERT INTO product (sku, name, category_id, supplier_id, price, stock, reorder_level) VALUES
 ('LAP-001','AeroBook 14 Laptop',        1, 1, 899.00,  40, 10),
 ('HDP-001','SoundWave Pro Headphones',  1, 5, 129.99, 120, 20),
 ('HDP-002','Wireless Earbuds',          1, 5,  49.99, 200, 30),
 ('ELE-001','USB-C Hub 7-in-1',          1, 1,  34.50, 150, 25),
 ('BK-001', 'Hands-On SQL',              2, 2,  39.90,  80, 15),
 ('BK-002', 'Python for Data Analysis',  2, 2,  44.90,  60, 15),
 ('BK-003', 'Statistics Made Simple',    2, 2,  29.90,  12, 10),
 ('HOM-001','Espresso Machine',          3, 3, 249.00,  30,  5),
 ('HOM-002','Smart Desk Lamp',           3, 3,  42.00,  90, 15),
 ('SPT-001','Yoga Mat Premium',          4, 4,  24.99, 110, 20),
 ('SPT-002','Adjustable Dumbbell Set',   4, 4, 159.00,   7,  5),
 ('SPT-003','Running Shoes TrailX',      4, 4,  89.95,  70, 15);

-- customer i ships to address i
INSERT INTO orders (customer_id, shipping_address_id, order_date, status) VALUES
 (1, 1,'2026-01-12','delivered'), (2, 2,'2026-01-20','delivered'), (3, 3,'2026-02-03','delivered'),
 (4, 4,'2026-02-14','delivered'), (5, 5,'2026-02-28','delivered'), (1, 1,'2026-03-05','delivered'),
 (6, 6,'2026-03-18','delivered'), (7, 7,'2026-04-02','delivered'), (3, 3,'2026-04-15','delivered'),
 (8, 8,'2026-05-07','delivered'), (9, 9,'2026-05-21','delivered'), (2, 2,'2026-06-09','delivered'),
 (10,10,'2026-07-01','shipped'),  (4, 4,'2026-08-12','shipped'),   (11,11,'2026-09-03','shipped'),
 (1, 1,'2026-09-25','paid'),      (6, 6,'2026-11-02','pending'),   (7, 7,'2026-11-15','pending'),
 (3, 3,'2026-11-28','pending');

INSERT INTO order_item (order_id, product_id, quantity) VALUES
 (1,1,1),(1,4,2),   (2,2,1),(2,5,1),   (3,5,2),(3,6,1),(3,7,1),  (4,8,1),(4,9,2),
 (5,10,2),(5,11,1), (6,2,1),           (7,12,1),(7,10,1),         (8,1,1),(8,4,1),
 (9,6,1),(9,3,2),   (10,8,1),(10,9,1), (11,3,1),(11,4,1),         (12,1,1),
 (13,8,1),(13,12,1),(14,2,2),          (15,7,2),(15,5,1),         (16,1,1),(16,3,1),
 (17,11,1),         (18,1,1),          (19,6,2),(19,5,1);

-- order 18 is cancelled: trigger 2 puts the laptop back into stock
UPDATE orders SET status = 'cancelled' WHERE order_id = 18;

-- completed payment for every paid, shipped or delivered order; payment method rotates
INSERT INTO payment (order_id, amount, method, status, paid_on)
SELECT order_id, total_amount,
       ELT(1 + order_id % 4, 'card', 'paypal', 'bank_transfer', 'klarna'),
       'completed', order_date
FROM orders WHERE status IN ('paid','shipped','delivered');

INSERT INTO payment (order_id, amount, method, status, paid_on) VALUES
 (17, 159.00, 'card',   'failed',   '2026-11-02'),
 (18, 899.00, 'paypal', 'refunded', '2026-11-16');

INSERT INTO review (product_id, customer_id, rating, comment, created_on) VALUES
 (1, 1,5,'Fast and light.','2026-01-25'),          (2, 1,5,'Excellent noise cancelling.','2026-03-20'),
 (2, 2,4,'Great sound, tight fit.','2026-02-01'),  (5, 2,5,'Best SQL book for beginners.','2026-02-05'),
 (5, 3,5,'Clear examples.','2026-02-20'),          (6, 3,4,'Dense but useful.','2026-04-28'),
 (7, 3,3,'A little basic.','2026-02-22'),          (8, 4,5,'Cafe quality at home.','2026-02-25'),
 (10,5,4,'Good grip.','2026-03-10'),               (11,5,2,'Handle loosened after a month.','2026-04-01'),
 (12,6,4,'Comfortable for long runs.','2026-04-01'),(1, 7,5,'Handles heavy workloads.','2026-04-20'),
 (9, 8,4,'Solid and bright.','2026-05-25'),        (3, 9,3,'Battery could be better.','2026-06-01');
