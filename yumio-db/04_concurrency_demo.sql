-- Two customers, one last pack. Open TWO query tabs with separate connections
-- (in Workbench: open the connection twice from the home screen) and run the steps in order.
USE yumio;

-- STEP 0 (tab A): one pack left, both carts contain it
UPDATE inventory SET stock_qty = 1 WHERE store_id = 2 AND product_id = 7;
DELETE FROM cart_items WHERE user_id IN (11, 12);
INSERT INTO cart_items (user_id, product_id, quantity) VALUES (11, 7, 1), (12, 7, 1);

-- STEP 1 (tab A): lock the row and do not commit yet
START TRANSACTION;
SELECT stock_qty FROM inventory WHERE store_id = 2 AND product_id = 7 FOR UPDATE;

-- STEP 2 (tab B): this checkout now WAITS for tab A
CALL sp_checkout(12, 3, UUID(), @order_b);

-- STEP 3 (tab A): customer A takes the pack. Tab B continues at once and fails with
--                 "BR-06: not enough stock: Olive Oil 500 ml". Nobody is sold a pack that does not exist.
UPDATE inventory SET stock_qty = stock_qty - 1 WHERE store_id = 2 AND product_id = 7;
COMMIT;

-- STEP 4 (tab A): put the shelf back
UPDATE inventory SET stock_qty = 30 WHERE store_id = 2 AND product_id = 7;
DELETE FROM cart_items WHERE user_id IN (11, 12);
