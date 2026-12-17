-- =====================================================================
-- File 3: queries. Each one answers a plain-English question.
-- Cancelled orders are not counted as sales.
-- Tip for the video: click inside one query and press Ctrl+Enter
-- (Command+Return on a Mac) to run just that query.
-- =====================================================================
USE shop;

-- Q1. Which electronics products cost less than 200 EUR?
SELECT p.name, p.price, p.stock
FROM product p JOIN category c ON c.category_id = p.category_id
WHERE c.name = 'Electronics' AND p.price < 200
ORDER BY p.price;

-- Q2. What did the customer in order 3 buy, and where was it sent?
SELECT o.order_id, CONCAT(c.first_name, ' ', c.last_name) AS customer, p.name AS product,
       oi.quantity, oi.unit_price, oi.quantity * oi.unit_price AS line_total, a.city AS ship_to
FROM orders o
JOIN customer   c  ON c.customer_id = o.customer_id
JOIN address    a  ON a.address_id  = o.shipping_address_id
JOIN order_item oi ON oi.order_id   = o.order_id
JOIN product    p  ON p.product_id  = oi.product_id
WHERE o.order_id = 3
ORDER BY p.name;

-- Q3. Which customers have never placed an order?
SELECT c.customer_id, c.first_name, c.last_name, c.is_active
FROM customer c LEFT JOIN orders o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL;

-- Q4. How much did each category earn?
SELECT cat.name AS category, SUM(oi.quantity) AS units_sold,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_item oi
JOIN orders   o   ON o.order_id = oi.order_id AND o.status <> 'cancelled'
JOIN product  p   ON p.product_id = oi.product_id
JOIN category cat ON cat.category_id = p.category_id
GROUP BY cat.name
ORDER BY revenue DESC;

-- Q5. Which customers have spent more than 500 EUR?
SELECT CONCAT(c.first_name, ' ', c.last_name) AS customer,
       COUNT(o.order_id) AS orders, SUM(o.total_amount) AS total_spent
FROM customer c JOIN orders o ON o.customer_id = c.customer_id AND o.status <> 'cancelled'
GROUP BY c.customer_id, c.first_name, c.last_name
HAVING SUM(o.total_amount) > 500
ORDER BY total_spent DESC;

-- Q6. Which products cost more than the average product?
SELECT name, price FROM product
WHERE price > (SELECT AVG(price) FROM product)
ORDER BY price DESC;

-- Q7. How much did the shop sell each month?
SELECT DATE_FORMAT(order_date, '%Y-%m') AS month, COUNT(*) AS orders, SUM(total_amount) AS revenue
FROM orders WHERE status <> 'cancelled'
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
ORDER BY month;

-- Q8. Who are the best customers? (ranking with a window function)
SELECT CONCAT(c.first_name, ' ', c.last_name) AS customer,
       SUM(o.total_amount) AS total_spent,
       RANK() OVER (ORDER BY SUM(o.total_amount) DESC) AS ranking
FROM customer c JOIN orders o ON o.customer_id = c.customer_id AND o.status <> 'cancelled'
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY ranking;

-- Q9. Group customers into Gold, Silver and Bronze by spending (CTE)
WITH spending AS (
    SELECT c.customer_id, CONCAT(c.first_name, ' ', c.last_name) AS customer,
           COALESCE(SUM(o.total_amount), 0) AS total_spent
    FROM customer c LEFT JOIN orders o ON o.customer_id = c.customer_id AND o.status <> 'cancelled'
    GROUP BY c.customer_id, c.first_name, c.last_name
)
SELECT customer, total_spent,
       CASE WHEN total_spent >= 1000 THEN 'Gold'
            WHEN total_spent >= 300  THEN 'Silver'
            WHEN total_spent > 0     THEN 'Bronze'
            ELSE 'No orders' END AS segment
FROM spending ORDER BY total_spent DESC;

-- Q10. Which products have at least two reviews, and how are they rated?
SELECT p.name, COUNT(r.review_id) AS reviews, ROUND(AVG(r.rating), 2) AS avg_rating
FROM product p JOIN review r ON r.product_id = p.product_id
GROUP BY p.name
HAVING COUNT(r.review_id) >= 2
ORDER BY avg_rating DESC, p.name;

-- Q11. Which products must be reordered, and from whom? (view)
SELECT name, stock, reorder_level, supplier, contact_email
FROM v_low_stock ORDER BY name;

-- Q12. Which payment method brings in the most money?
SELECT method, COUNT(*) AS payments, SUM(amount) AS total
FROM payment WHERE status = 'completed'
GROUP BY method ORDER BY total DESC;
