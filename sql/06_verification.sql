-- =====================================================================
-- File 6: verification. Every check should show 0 problems.
-- =====================================================================
USE shop;

-- V1. Orders whose stored total differs from the sum of their lines
SELECT COUNT(*) AS wrong_totals
FROM orders o
WHERE o.total_amount <> (SELECT COALESCE(SUM(quantity * unit_price), 0) FROM order_item WHERE order_id = o.order_id);

-- V2. Products whose stock log disagrees with the units sold in non-cancelled orders
SELECT COUNT(*) AS wrong_stock_logs
FROM product p
WHERE -COALESCE((SELECT SUM(change_qty) FROM inventory_log WHERE product_id = p.product_id), 0)
   <> COALESCE((SELECT SUM(oi.quantity) FROM order_item oi JOIN orders o ON o.order_id = oi.order_id
                WHERE oi.product_id = p.product_id AND o.status <> 'cancelled'), 0);

-- V3. Revenue from the view equals revenue from the orders table
SELECT (SELECT SUM(revenue) FROM v_product_sales) AS revenue_by_product,
       (SELECT SUM(total_amount) FROM orders WHERE status <> 'cancelled') AS revenue_by_order;
