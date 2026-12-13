-- Yumio - Squad 5 - Database Systems I
-- 01_schema_ddl.sql: database, 15 tables, views, triggers, procedures, expiry event.
-- Run order: 01_schema_ddl.sql, 02_data_seed.sql, 03_business_queries.sql
-- Target: MySQL 8.0.16+ (InnoDB, enforced CHECK constraints). Works in MySQL Workbench.
-- WARNING: drops and recreates the `yumio` database.

DROP DATABASE IF EXISTS yumio;
CREATE DATABASE yumio CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE yumio;

CREATE TABLE stores (
  store_id     INT UNSIGNED NOT NULL AUTO_INCREMENT,
  store_name   VARCHAR(100) NOT NULL,
  district     VARCHAR(50)  NOT NULL,
  address_line VARCHAR(255) NOT NULL,
  is_active    BOOLEAN      NOT NULL DEFAULT TRUE,
  PRIMARY KEY (store_id),
  UNIQUE KEY uq_stores_name (store_name),
  UNIQUE KEY uq_stores_district (district)                       -- BR-01
) ENGINE=InnoDB;

CREATE TABLE users (
  user_id       BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  full_name     VARCHAR(100) NOT NULL,
  email         VARCHAR(150) NOT NULL,
  phone         VARCHAR(20)  NOT NULL,
  password_hash CHAR(60)     NOT NULL,
  role          ENUM('CUSTOMER','CREATOR','PICKER','COURIER','ADMIN') NOT NULL DEFAULT 'CUSTOMER',
  store_id      INT UNSIGNED NULL,
  is_active     BOOLEAN      NOT NULL DEFAULT TRUE,              -- BR-14
  created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id),
  UNIQUE KEY uq_users_email (email),
  UNIQUE KEY uq_users_phone (phone),
  CONSTRAINT fk_users_store FOREIGN KEY (store_id) REFERENCES stores (store_id) ON DELETE RESTRICT,
  CONSTRAINT ck_users_role_store CHECK (
    (role IN ('PICKER','COURIER') AND store_id IS NOT NULL) OR
    (role NOT IN ('PICKER','COURIER') AND store_id IS NULL))
) ENGINE=InnoDB;

CREATE TABLE addresses (
  address_id   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id      BIGINT UNSIGNED NOT NULL,
  label        VARCHAR(30)  NOT NULL,
  district     VARCHAR(50)  NOT NULL,
  address_line VARCHAR(255) NOT NULL,
  latitude     DECIMAL(9,6) NOT NULL,
  longitude    DECIMAL(9,6) NOT NULL,
  PRIMARY KEY (address_id),
  CONSTRAINT fk_addresses_user FOREIGN KEY (user_id) REFERENCES users (user_id) ON DELETE CASCADE,
  CONSTRAINT ck_addresses_lat CHECK (latitude  BETWEEN  -90 AND  90),
  CONSTRAINT ck_addresses_lng CHECK (longitude BETWEEN -180 AND 180)
) ENGINE=InnoDB;

CREATE TABLE products (
  product_id   INT UNSIGNED NOT NULL AUTO_INCREMENT,
  barcode      VARCHAR(14)  NOT NULL,
  product_name VARCHAR(120) NOT NULL,
  category     ENUM('PRODUCE','DAIRY','MEAT','DRY_GOODS','SPICES','BEVERAGE','FROZEN','OTHER') NOT NULL,
  pack_size    DECIMAL(8,2) NOT NULL,
  pack_unit    ENUM('g','ml','pcs') NOT NULL,
  price        DECIMAL(10,2) NOT NULL,
  is_active    BOOLEAN NOT NULL DEFAULT TRUE,
  PRIMARY KEY (product_id),
  UNIQUE KEY uq_products_barcode (barcode),
  CONSTRAINT ck_products_pack  CHECK (pack_size > 0),
  CONSTRAINT ck_products_price CHECK (price > 0)                 -- BR-13
) ENGINE=InnoDB;

CREATE TABLE inventory (
  store_id   INT UNSIGNED NOT NULL,
  product_id INT UNSIGNED NOT NULL,
  stock_qty  INT NOT NULL DEFAULT 0,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (store_id, product_id),
  CONSTRAINT fk_inventory_store   FOREIGN KEY (store_id)   REFERENCES stores (store_id)     ON DELETE RESTRICT,
  CONSTRAINT fk_inventory_product FOREIGN KEY (product_id) REFERENCES products (product_id) ON DELETE RESTRICT,
  CONSTRAINT ck_inventory_stock CHECK (stock_qty >= 0)           -- BR-13
) ENGINE=InnoDB;

CREATE TABLE recipes (
  recipe_id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  creator_id   BIGINT UNSIGNED NOT NULL,
  title        VARCHAR(150) NOT NULL,
  description  TEXT NULL,
  video_url    VARCHAR(500) NOT NULL,
  duration_sec SMALLINT UNSIGNED NOT NULL,
  servings     TINYINT UNSIGNED NOT NULL,
  prep_minutes SMALLINT UNSIGNED NOT NULL,
  status       ENUM('DRAFT','PENDING_REVIEW','APPROVED','REJECTED') NOT NULL DEFAULT 'DRAFT',
  created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (recipe_id),
  KEY ix_recipes_feed (status, created_at),
  CONSTRAINT fk_recipes_creator FOREIGN KEY (creator_id) REFERENCES users (user_id) ON DELETE RESTRICT,
  CONSTRAINT ck_recipes_duration CHECK (duration_sec BETWEEN 5 AND 180),
  CONSTRAINT ck_recipes_servings CHECK (servings BETWEEN 1 AND 12),  -- BR-10
  CONSTRAINT ck_recipes_prep     CHECK (prep_minutes > 0)
) ENGINE=InnoDB;

CREATE TABLE recipe_ingredients (
  recipe_id    BIGINT UNSIGNED NOT NULL,
  product_id   INT UNSIGNED NOT NULL,
  amount       DECIMAL(8,2) NOT NULL COMMENT 'in the pack_unit of product_id',
  display_text VARCHAR(100) NOT NULL,
  substitute_product_id INT UNSIGNED NULL,
  sort_order   TINYINT UNSIGNED NOT NULL,
  PRIMARY KEY (recipe_id, product_id),
  CONSTRAINT fk_ri_recipe     FOREIGN KEY (recipe_id)  REFERENCES recipes (recipe_id)   ON DELETE CASCADE,
  CONSTRAINT fk_ri_product    FOREIGN KEY (product_id) REFERENCES products (product_id) ON DELETE RESTRICT,
  CONSTRAINT fk_ri_substitute FOREIGN KEY (substitute_product_id) REFERENCES products (product_id) ON DELETE RESTRICT,
  CONSTRAINT ck_ri_amount     CHECK (amount > 0),
  CONSTRAINT ck_ri_substitute CHECK (substitute_product_id IS NULL OR substitute_product_id <> product_id)
) ENGINE=InnoDB;

CREATE TABLE cart_items (
  user_id    BIGINT UNSIGNED NOT NULL,
  product_id INT UNSIGNED NOT NULL,
  quantity   TINYINT UNSIGNED NOT NULL,
  source_recipe_id BIGINT UNSIGNED NULL,
  added_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id, product_id),
  CONSTRAINT fk_cart_user    FOREIGN KEY (user_id)    REFERENCES users (user_id)       ON DELETE CASCADE,
  CONSTRAINT fk_cart_product FOREIGN KEY (product_id) REFERENCES products (product_id) ON DELETE CASCADE,
  CONSTRAINT fk_cart_recipe  FOREIGN KEY (source_recipe_id) REFERENCES recipes (recipe_id) ON DELETE SET NULL,
  CONSTRAINT ck_cart_quantity CHECK (quantity BETWEEN 1 AND 10)  -- BR-05
) ENGINE=InnoDB;

CREATE TABLE orders (
  order_id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  customer_id BIGINT UNSIGNED NOT NULL,
  store_id    INT UNSIGNED    NOT NULL,                          -- BR-01
  address_id  BIGINT UNSIGNED NOT NULL,
  courier_id  BIGINT UNSIGNED NULL,
  status ENUM('PENDING_PAYMENT','CONFIRMED','PICKING','OUT_FOR_DELIVERY',
              'DELIVERED','CANCELLED','EXPIRED') NOT NULL DEFAULT 'PENDING_PAYMENT',  -- BR-07
  delivery_fee     DECIMAL(6,2) NOT NULL,                        -- BR-03 snapshot
  idempotency_key  CHAR(36)  NOT NULL,
  placed_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  payment_deadline TIMESTAMP NOT NULL,                           -- BR-06
  delivered_at     TIMESTAMP NULL,
  PRIMARY KEY (order_id),
  UNIQUE KEY uq_orders_idempotency (idempotency_key),
  KEY ix_orders_expiry (status, payment_deadline),
  CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES users (user_id)         ON DELETE RESTRICT,  -- BR-14
  CONSTRAINT fk_orders_store    FOREIGN KEY (store_id)    REFERENCES stores (store_id)       ON DELETE RESTRICT,
  CONSTRAINT fk_orders_address  FOREIGN KEY (address_id)  REFERENCES addresses (address_id)  ON DELETE RESTRICT,
  CONSTRAINT fk_orders_courier  FOREIGN KEY (courier_id)  REFERENCES users (user_id)         ON DELETE RESTRICT,
  CONSTRAINT ck_orders_fee       CHECK (delivery_fee IN (0.00, 29.90)),
  CONSTRAINT ck_orders_deadline  CHECK (payment_deadline > placed_at),
  CONSTRAINT ck_orders_delivered CHECK (delivered_at IS NULL OR delivered_at > placed_at)
) ENGINE=InnoDB;

CREATE TABLE order_items (
  order_id   BIGINT UNSIGNED NOT NULL,
  product_id INT UNSIGNED NOT NULL,
  quantity   TINYINT UNSIGNED NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL,                             -- BR-09 snapshot
  source_recipe_id BIGINT UNSIGNED NULL,
  PRIMARY KEY (order_id, product_id),
  CONSTRAINT fk_oi_order   FOREIGN KEY (order_id)   REFERENCES orders (order_id)     ON DELETE CASCADE,
  CONSTRAINT fk_oi_product FOREIGN KEY (product_id) REFERENCES products (product_id) ON DELETE RESTRICT,
  CONSTRAINT fk_oi_recipe  FOREIGN KEY (source_recipe_id) REFERENCES recipes (recipe_id) ON DELETE SET NULL,
  CONSTRAINT ck_oi_quantity CHECK (quantity BETWEEN 1 AND 10),
  CONSTRAINT ck_oi_price    CHECK (unit_price > 0)
) ENGINE=InnoDB;

CREATE TABLE payments (
  payment_id   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  order_id     BIGINT UNSIGNED NOT NULL,
  amount       DECIMAL(10,2) NOT NULL,
  method       ENUM('CARD','WALLET') NOT NULL,
  provider_ref VARCHAR(64) NOT NULL,
  card_last4   CHAR(4) NULL,
  status       ENUM('AUTHORIZED','CAPTURED','FAILED','REFUNDED') NOT NULL,
  created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (payment_id),
  UNIQUE KEY uq_payments_order (order_id),                       -- 1:1 with orders
  UNIQUE KEY uq_payments_provider_ref (provider_ref),
  CONSTRAINT fk_payments_order FOREIGN KEY (order_id) REFERENCES orders (order_id) ON DELETE RESTRICT,
  CONSTRAINT ck_payments_amount CHECK (amount > 0)
) ENGINE=InnoDB;

CREATE TABLE recipe_ratings (
  rating_id   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  recipe_id   BIGINT UNSIGNED NOT NULL,
  customer_id BIGINT UNSIGNED NOT NULL,
  score       TINYINT UNSIGNED NOT NULL,
  comment     VARCHAR(500) NULL,
  created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (rating_id),
  UNIQUE KEY uq_ratings_once (recipe_id, customer_id),           -- BR-12
  CONSTRAINT fk_ratings_recipe   FOREIGN KEY (recipe_id)   REFERENCES recipes (recipe_id) ON DELETE CASCADE,
  CONSTRAINT fk_ratings_customer FOREIGN KEY (customer_id) REFERENCES users (user_id)     ON DELETE CASCADE,
  CONSTRAINT ck_ratings_score CHECK (score BETWEEN 1 AND 5)
) ENGINE=InnoDB;

-- Who / what / when. Filled only by triggers (02_logic.sql). actor_id NULL = system job.
CREATE TABLE audit_log (
  log_id     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  actor_id   BIGINT UNSIGNED NULL,
  action     VARCHAR(40) NOT NULL,
  entity     VARCHAR(40) NOT NULL,
  entity_id  BIGINT UNSIGNED NOT NULL,
  old_value  VARCHAR(100) NULL,
  new_value  VARCHAR(100) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (log_id),
  KEY ix_audit_entity (entity, entity_id),
  CONSTRAINT fk_audit_actor FOREIGN KEY (actor_id) REFERENCES users (user_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- Gapless legal numbering. AUTO_INCREMENT leaves gaps after a rollback, so the last number of each
-- year is kept in one row; it is locked and increased in the same transaction as the invoice.
CREATE TABLE invoice_counters (
  invoice_year SMALLINT UNSIGNED NOT NULL,
  last_no      INT UNSIGNED NOT NULL,
  PRIMARY KEY (invoice_year)
) ENGINE=InnoDB;

-- One invoice per delivered order. Number text, date, VAT and total are derived in v_invoices.
CREATE TABLE invoices (
  invoice_year SMALLINT UNSIGNED NOT NULL,
  seq_no       INT UNSIGNED NOT NULL,
  order_id     BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (invoice_year, seq_no),
  UNIQUE KEY uq_invoices_order (order_id),
  CONSTRAINT fk_invoices_counter FOREIGN KEY (invoice_year) REFERENCES invoice_counters (invoice_year) ON DELETE RESTRICT,
  CONSTRAINT fk_invoices_order   FOREIGN KEY (order_id)     REFERENCES orders (order_id)               ON DELETE RESTRICT,
  CONSTRAINT ck_invoices_seq CHECK (seq_no > 0)
) ENGINE=InnoDB;

-- Audit actor: the API runs  SET @app_user_id = <user>  before direct admin updates;
-- the procedures below set it themselves.

-- ---------- Views: derived values are computed, never stored ----------
CREATE VIEW v_order_totals AS
SELECT o.order_id, o.customer_id, o.store_id, o.status,
       SUM(oi.quantity * oi.unit_price) AS subtotal,
       o.delivery_fee,
       SUM(oi.quantity * oi.unit_price) + o.delivery_fee AS total
FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY o.order_id;

CREATE VIEW v_cart_totals AS
SELECT ci.user_id, COUNT(*) AS line_count, SUM(ci.quantity * p.price) AS subtotal
FROM cart_items ci JOIN products p ON p.product_id = ci.product_id
GROUP BY ci.user_id;

CREATE VIEW v_reels_feed AS                                      -- BR-10
SELECT r.recipe_id, r.title, u.full_name AS creator, r.video_url, r.servings, r.prep_minutes,
       ROUND(AVG(rr.score), 2) AS avg_rating, COUNT(rr.rating_id) AS rating_count, r.created_at
FROM recipes r
JOIN users u ON u.user_id = r.creator_id
LEFT JOIN recipe_ratings rr ON rr.recipe_id = r.recipe_id
WHERE r.status = 'APPROVED'
GROUP BY r.recipe_id;

CREATE VIEW v_creator_earnings AS                                -- BR-11
SELECT r.creator_id, u.full_name AS creator,
       SUM(oi.quantity * oi.unit_price) AS delivered_sales,
       ROUND(SUM(oi.quantity * oi.unit_price) * 0.03, 2) AS earnings
FROM order_items oi
JOIN orders  o ON o.order_id  = oi.order_id AND o.status = 'DELIVERED'
JOIN recipes r ON r.recipe_id = oi.source_recipe_id
JOIN users   u ON u.user_id   = r.creator_id
GROUP BY r.creator_id;

-- VAT is included in prices. Project assumption: food 1 %, delivery service 20 %.
CREATE VIEW v_invoices AS
SELECT CONCAT('YUM', i.invoice_year, LPAD(i.seq_no, 9, '0')) AS invoice_no,
       i.invoice_year, i.seq_no, i.order_id, o.delivered_at AS issued_at,
       t.subtotal, t.delivery_fee, t.total,
       ROUND(t.subtotal - t.subtotal / 1.01 + t.delivery_fee - t.delivery_fee / 1.20, 2) AS vat_included
FROM invoices i
JOIN orders o         ON o.order_id = i.order_id
JOIN v_order_totals t ON t.order_id = i.order_id;

-- KVKK: what screens and reports may show about a customer.
CREATE VIEW v_customers_masked AS
SELECT user_id,
       CONCAT(LEFT(full_name, 1), '*** ', LEFT(SUBSTRING_INDEX(full_name, ' ', -1), 1), '***') AS full_name,
       CONCAT(LEFT(email, 1), '***@', SUBSTRING_INDEX(email, '@', -1)) AS email,
       CONCAT(LEFT(phone, 3), ' *** *** ', RIGHT(phone, 2)) AS phone,
       is_active, created_at
FROM users WHERE role = 'CUSTOMER';

-- Dashboard views (placed orders that were delivered)
CREATE VIEW v_daily_sales AS
SELECT DATE(o.placed_at) AS sales_date, COUNT(*) AS orders, SUM(t.total) AS revenue
FROM orders o JOIN v_order_totals t ON t.order_id = o.order_id
WHERE o.status = 'DELIVERED'
GROUP BY DATE(o.placed_at);

CREATE VIEW v_hourly_orders AS
SELECT HOUR(placed_at) AS hour_of_day, COUNT(*) AS orders
FROM orders WHERE status = 'DELIVERED' GROUP BY HOUR(placed_at);

CREATE VIEW v_store_performance AS
SELECT s.store_id, s.store_name, s.is_active,
       COUNT(o.order_id) AS orders,
       COALESCE(SUM(o.status = 'DELIVERED'), 0) AS delivered_orders,
       COALESCE(SUM(o.status IN ('CANCELLED','EXPIRED')), 0) AS lost_orders,
       COALESCE(SUM(IF(o.status = 'DELIVERED', t.total, 0)), 0) AS revenue,
       ROUND(AVG(TIMESTAMPDIFF(MINUTE, o.placed_at, o.delivered_at)), 1) AS avg_minutes
FROM stores s
LEFT JOIN orders o         ON o.store_id = s.store_id
LEFT JOIN v_order_totals t ON t.order_id = o.order_id
GROUP BY s.store_id;

DELIMITER $$

-- ---------- Triggers ----------
-- BR-05: at most 40 distinct products per cart.
CREATE TRIGGER trg_cart_max_lines BEFORE INSERT ON cart_items FOR EACH ROW
BEGIN
  IF (SELECT COUNT(*) FROM cart_items
      WHERE user_id = NEW.user_id AND product_id <> NEW.product_id) >= 40 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-05: a cart may hold at most 40 distinct products';
  END IF;
END$$

-- BR-01/02/03 safety net. At this moment the lines are still in cart_items.
CREATE TRIGGER trg_orders_before_insert BEFORE INSERT ON orders FOR EACH ROW
BEGIN
  DECLARE v_subtotal DECIMAL(12,2);
  IF NEW.status <> 'PENDING_PAYMENT' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-07: a new order must start as PENDING_PAYMENT';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM addresses a
                 JOIN stores s ON s.district = a.district AND s.is_active
                 WHERE a.address_id = NEW.address_id AND a.user_id = NEW.customer_id
                   AND s.store_id = NEW.store_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-01: store does not serve this customer address';
  END IF;
  SELECT COALESCE(SUM(ci.quantity * p.price), 0) INTO v_subtotal
  FROM cart_items ci JOIN products p ON p.product_id = ci.product_id
  WHERE ci.user_id = NEW.customer_id;
  IF v_subtotal < 150 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-02: minimum basket is 150.00 TRY';
  END IF;
  IF NEW.delivery_fee <> IF(v_subtotal < 400, 29.90, 0.00) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-03: wrong delivery fee for this subtotal';
  END IF;
END$$

-- BR-07: the only legal transitions.
CREATE TRIGGER trg_orders_state_machine BEFORE UPDATE ON orders FOR EACH ROW
BEGIN
  IF NEW.status <> OLD.status AND NOT (
       (OLD.status = 'PENDING_PAYMENT'  AND NEW.status IN ('CONFIRMED','EXPIRED','CANCELLED'))
    OR (OLD.status = 'CONFIRMED'        AND NEW.status IN ('PICKING','CANCELLED'))
    OR (OLD.status = 'PICKING'          AND NEW.status = 'OUT_FOR_DELIVERY')
    OR (OLD.status = 'OUT_FOR_DELIVERY' AND NEW.status = 'DELIVERED')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-07: invalid order status transition';
  END IF;
  IF NEW.delivery_fee <> OLD.delivery_fee THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-03: delivery fee is frozen at checkout';
  END IF;
END$$

-- Writes the audit row and, on delivery, the next gapless invoice number.
CREATE TRIGGER trg_orders_after_update AFTER UPDATE ON orders FOR EACH ROW
BEGIN
  IF NEW.status <> OLD.status THEN
    INSERT INTO audit_log (actor_id, action, entity, entity_id, old_value, new_value)
    VALUES (@app_user_id, 'STATUS_CHANGE', 'orders', NEW.order_id, OLD.status, NEW.status);
  END IF;
  IF NEW.status = 'DELIVERED' AND OLD.status <> 'DELIVERED' THEN
    INSERT INTO invoice_counters (invoice_year, last_no) VALUES (YEAR(NEW.delivered_at), 1)
    ON DUPLICATE KEY UPDATE last_no = last_no + 1;     -- row lock: next delivery waits for our commit
    INSERT INTO invoices (invoice_year, seq_no, order_id)
    SELECT invoice_year, last_no, NEW.order_id FROM invoice_counters WHERE invoice_year = YEAR(NEW.delivered_at);
  END IF;
END$$

-- BR-09: order lines are immutable.
CREATE TRIGGER trg_order_items_immutable BEFORE UPDATE ON order_items FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-09: order lines are frozen at checkout'$$

-- Legal documents are never changed or removed.
CREATE TRIGGER trg_invoices_no_update BEFORE UPDATE ON invoices FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invoices cannot be changed'$$
CREATE TRIGGER trg_invoices_no_delete BEFORE DELETE ON invoices FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invoices cannot be deleted'$$

-- BR-10: a recipe starts as DRAFT and needs 3+ ingredients on active products to leave it.
CREATE TRIGGER trg_recipes_start_draft BEFORE INSERT ON recipes FOR EACH ROW
BEGIN
  IF NEW.status <> 'DRAFT' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-10: a new recipe must start as DRAFT';
  END IF;
END$$

CREATE TRIGGER trg_recipes_submit BEFORE UPDATE ON recipes FOR EACH ROW
BEGIN
  DECLARE v_total, v_active INT;
  IF NEW.status <> OLD.status AND NEW.status IN ('PENDING_REVIEW','APPROVED') THEN
    SELECT COUNT(*), COALESCE(SUM(p.is_active), 0) INTO v_total, v_active
    FROM recipe_ingredients ri JOIN products p ON p.product_id = ri.product_id
    WHERE ri.recipe_id = NEW.recipe_id;
    IF v_total < 3 OR v_active < v_total THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-10: at least 3 ingredients, all on active products, are required';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_recipes_audit AFTER UPDATE ON recipes FOR EACH ROW
BEGIN
  IF NEW.status <> OLD.status THEN
    INSERT INTO audit_log (actor_id, action, entity, entity_id, old_value, new_value)
    VALUES (@app_user_id, 'STATUS_CHANGE', 'recipes', NEW.recipe_id, OLD.status, NEW.status);
  END IF;
END$$

-- BR-10: ingredients cannot be removed once the recipe has been submitted.
CREATE TRIGGER trg_ri_protect BEFORE DELETE ON recipe_ingredients FOR EACH ROW
BEGIN
  IF (SELECT status FROM recipes WHERE recipe_id = OLD.recipe_id) IN ('PENDING_REVIEW','APPROVED') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-10: ingredients of a submitted recipe cannot be removed';
  END IF;
END$$

-- BR-12: purchase-verified ratings (UNIQUE handles "only once").
CREATE TRIGGER trg_ratings_verified BEFORE INSERT ON recipe_ratings FOR EACH ROW
BEGIN
  IF NOT EXISTS (SELECT 1 FROM order_items oi JOIN orders o ON o.order_id = oi.order_id
                 WHERE o.customer_id = NEW.customer_id AND o.status = 'DELIVERED'
                   AND oi.source_recipe_id = NEW.recipe_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-12: only customers with a delivered order of this recipe may rate it';
  END IF;
END$$

CREATE TRIGGER trg_products_audit AFTER UPDATE ON products FOR EACH ROW
BEGIN
  IF NEW.price <> OLD.price THEN
    INSERT INTO audit_log (actor_id, action, entity, entity_id, old_value, new_value)
    VALUES (@app_user_id, 'PRICE_CHANGE', 'products', NEW.product_id, OLD.price, NEW.price);
  END IF;
  IF NEW.is_active <> OLD.is_active THEN
    INSERT INTO audit_log (actor_id, action, entity, entity_id, old_value, new_value)
    VALUES (@app_user_id, 'ACTIVE_CHANGE', 'products', NEW.product_id, OLD.is_active, NEW.is_active);
  END IF;
END$$

-- ---------- Procedures ----------
-- BR-04: one-tap add. Returns one row per ingredient: ADDED / SUBSTITUTED / SKIPPED.
CREATE PROCEDURE sp_add_recipe_to_cart(
  IN p_user_id BIGINT UNSIGNED, IN p_address_id BIGINT UNSIGNED,
  IN p_recipe_id BIGINT UNSIGNED, IN p_servings INT)
BEGIN
  DECLARE v_store INT UNSIGNED;
  DECLARE v_base  INT;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  IF p_servings IS NULL OR p_servings < 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-04: requested servings must be at least 1';
  END IF;
  SELECT MAX(s.store_id) INTO v_store
  FROM addresses a JOIN stores s ON s.district = a.district AND s.is_active
  WHERE a.address_id = p_address_id AND a.user_id = p_user_id;
  IF v_store IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-01: no active store serves this address';
  END IF;
  SELECT MAX(servings) INTO v_base FROM recipes WHERE recipe_id = p_recipe_id AND status = 'APPROVED';
  IF v_base IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-10: recipe is not available';
  END IF;

  DROP TEMPORARY TABLE IF EXISTS tmp_one_tap;
  START TRANSACTION;
  -- The substitute is usable only if it is sold in the same unit (g/ml/pcs).
  CREATE TEMPORARY TABLE tmp_one_tap AS
  SELECT x.sort_order, x.display_text, x.result, x.chosen_id,
         GREATEST(1, CEIL(x.amount * p_servings / v_base / x.pack)) AS packs
  FROM (
    SELECT ri.sort_order, ri.display_text, ri.amount,
      CASE WHEN p.is_active AND ip.stock_qty > 0 THEN 'ADDED'
           WHEN s.is_active AND s.pack_unit = p.pack_unit AND ins.stock_qty > 0 THEN 'SUBSTITUTED'
           ELSE 'SKIPPED' END AS result,
      CASE WHEN p.is_active AND ip.stock_qty > 0 THEN p.product_id
           WHEN s.is_active AND s.pack_unit = p.pack_unit AND ins.stock_qty > 0 THEN s.product_id
           END AS chosen_id,
      CASE WHEN p.is_active AND ip.stock_qty > 0 THEN p.pack_size ELSE s.pack_size END AS pack
    FROM recipe_ingredients ri
    JOIN products p ON p.product_id = ri.product_id
    LEFT JOIN products  s   ON s.product_id = ri.substitute_product_id
    LEFT JOIN inventory ip  ON ip.store_id  = v_store AND ip.product_id  = p.product_id
    LEFT JOIN inventory ins ON ins.store_id = v_store AND ins.product_id = s.product_id
    WHERE ri.recipe_id = p_recipe_id) x;

  -- Already in the cart: quantities are added up, capped at the BR-05 limit of 10.
  INSERT INTO cart_items (user_id, product_id, quantity, source_recipe_id)
  SELECT n.user_id, n.product_id, n.qty, n.recipe_id
  FROM (SELECT p_user_id AS user_id, chosen_id AS product_id,
               LEAST(10, SUM(packs)) AS qty, p_recipe_id AS recipe_id
        FROM tmp_one_tap WHERE chosen_id IS NOT NULL GROUP BY chosen_id) AS n
  ON DUPLICATE KEY UPDATE quantity = LEAST(10, cart_items.quantity + n.qty),
                          source_recipe_id = n.recipe_id;
  COMMIT;

  SELECT t.display_text, t.result, p.product_name,
         IF(t.chosen_id IS NULL, NULL, t.packs) AS packs_needed,
         ci.quantity AS cart_quantity
  FROM tmp_one_tap t
  LEFT JOIN products p    ON p.product_id = t.chosen_id
  LEFT JOIN cart_items ci ON ci.user_id = p_user_id AND ci.product_id = t.chosen_id
  ORDER BY t.sort_order;
  DROP TEMPORARY TABLE tmp_one_tap;
END$$

-- BR-01/02/03/05/06/09 + idempotency. Call outside an open transaction.
CREATE PROCEDURE sp_checkout(
  IN p_user_id BIGINT UNSIGNED, IN p_address_id BIGINT UNSIGNED,
  IN p_key CHAR(36), OUT p_order_id BIGINT UNSIGNED)
proc: BEGIN
  DECLARE v_store INT UNSIGNED;
  DECLARE v_active BOOLEAN;
  DECLARE v_lines INT;
  DECLARE v_subtotal DECIMAL(12,2);
  DECLARE v_short, v_msg TEXT;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  SET p_order_id = NULL, @app_user_id = p_user_id;
  -- READ COMMITTED: reads made after waiting for a lock see the latest committed data.
  SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
  START TRANSACTION;

  -- Serialize checkouts of the same customer, so a double tap finds the first order.
  SELECT MAX(is_active) INTO v_active FROM users WHERE user_id = p_user_id FOR UPDATE;
  IF v_active IS NOT TRUE THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-14: account is not active';
  END IF;
  SELECT MAX(order_id) INTO p_order_id FROM orders
  WHERE idempotency_key = p_key AND customer_id = p_user_id;
  IF p_order_id IS NOT NULL THEN
    COMMIT;
    LEAVE proc;
  END IF;

  SELECT MAX(s.store_id) INTO v_store
  FROM addresses a JOIN stores s ON s.district = a.district AND s.is_active
  WHERE a.address_id = p_address_id AND a.user_id = p_user_id;
  IF v_store IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-01: no active store serves this address';
  END IF;

  -- Lock stock rows in product_id order (cart PK order), prices are share-locked.
  SELECT COUNT(*), SUM(ci.quantity * p.price),
         GROUP_CONCAT(IF(p.is_active AND COALESCE(i.stock_qty, 0) >= ci.quantity, NULL, p.product_name) SEPARATOR ', ')
    INTO v_lines, v_subtotal, v_short
  FROM cart_items ci FORCE INDEX (PRIMARY)
  STRAIGHT_JOIN products p ON p.product_id = ci.product_id
  LEFT JOIN inventory i ON i.store_id = v_store AND i.product_id = ci.product_id
  WHERE ci.user_id = p_user_id
  FOR UPDATE OF ci, i FOR SHARE OF p;

  IF v_lines = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cart is empty';
  END IF;
  IF v_short IS NOT NULL THEN
    SET v_msg = LEFT(CONCAT('BR-06: not enough stock: ', v_short), 128);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
  END IF;

  INSERT INTO orders (customer_id, store_id, address_id, delivery_fee, idempotency_key, payment_deadline)
  VALUES (p_user_id, v_store, p_address_id, IF(v_subtotal < 400, 29.90, 0.00), p_key,
          NOW() + INTERVAL 10 MINUTE);
  SET p_order_id = LAST_INSERT_ID();

  INSERT INTO order_items (order_id, product_id, quantity, unit_price, source_recipe_id)
  SELECT p_order_id, ci.product_id, ci.quantity, p.price, ci.source_recipe_id
  FROM cart_items ci JOIN products p ON p.product_id = ci.product_id
  WHERE ci.user_id = p_user_id;

  UPDATE inventory i
  JOIN cart_items ci ON ci.product_id = i.product_id AND ci.user_id = p_user_id
  SET i.stock_qty = i.stock_qty - ci.quantity
  WHERE i.store_id = v_store;

  DELETE FROM cart_items WHERE user_id = p_user_id;
  COMMIT;
END$$

-- Gateway webhook. A payment that arrives too late is stored as REFUNDED (BR-06).
CREATE PROCEDURE sp_capture_payment(
  IN p_order_id BIGINT UNSIGNED, IN p_amount DECIMAL(10,2), IN p_method VARCHAR(10),
  IN p_provider_ref VARCHAR(64), IN p_last4 CHAR(4))
proc: BEGIN
  DECLARE v_status VARCHAR(20);
  DECLARE v_deadline TIMESTAMP;
  DECLARE v_total DECIMAL(12,2);
  DECLARE v_ok BOOLEAN;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  SET @app_user_id = NULL;
  SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
  START TRANSACTION;
  SELECT MAX(status), MAX(payment_deadline) INTO v_status, v_deadline
  FROM orders WHERE order_id = p_order_id FOR UPDATE;
  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Order not found';
  END IF;
  -- The gateway may send the same webhook twice.
  IF EXISTS (SELECT 1 FROM payments WHERE order_id = p_order_id AND provider_ref = p_provider_ref) THEN
    COMMIT;
    LEAVE proc;
  END IF;
  SELECT total INTO v_total FROM v_order_totals WHERE order_id = p_order_id;
  IF p_amount <> v_total THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment amount does not match the order total';
  END IF;

  SET v_ok = (v_status = 'PENDING_PAYMENT' AND NOW() <= v_deadline);
  INSERT INTO payments (order_id, amount, method, provider_ref, card_last4, status)
  VALUES (p_order_id, p_amount, p_method, p_provider_ref, p_last4, IF(v_ok, 'CAPTURED', 'REFUNDED'));
  IF v_ok THEN
    UPDATE orders SET status = 'CONFIRMED' WHERE order_id = p_order_id AND status = 'PENDING_PAYMENT';
  END IF;
  COMMIT;
END$$

-- BR-08: cancel, return stock, refund.
CREATE PROCEDURE sp_cancel_order(IN p_customer_id BIGINT UNSIGNED, IN p_order_id BIGINT UNSIGNED)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  SET @app_user_id = p_customer_id;
  START TRANSACTION;
  UPDATE orders SET status = 'CANCELLED'
  WHERE order_id = p_order_id AND customer_id = p_customer_id
    AND status IN ('PENDING_PAYMENT','CONFIRMED');
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-08: order can no longer be cancelled';
  END IF;
  UPDATE inventory i
  JOIN orders o       ON o.store_id = i.store_id
  JOIN order_items oi ON oi.order_id = o.order_id AND oi.product_id = i.product_id
  SET i.stock_qty = i.stock_qty + oi.quantity
  WHERE o.order_id = p_order_id;
  UPDATE payments SET status = 'REFUNDED' WHERE order_id = p_order_id AND status IN ('AUTHORIZED','CAPTURED');
  COMMIT;
END$$

-- BR-07: picker / courier actions, only in their own store.
CREATE PROCEDURE sp_advance_order(
  IN p_staff_id BIGINT UNSIGNED, IN p_order_id BIGINT UNSIGNED, IN p_new_status VARCHAR(20))
BEGIN
  DECLARE v_role VARCHAR(10);
  DECLARE v_store INT UNSIGNED;
  DECLARE v_rows INT DEFAULT 0;
  SET @app_user_id = p_staff_id;
  SELECT MAX(role), MAX(store_id) INTO v_role, v_store
  FROM users WHERE user_id = p_staff_id AND is_active;

  IF p_new_status = 'PICKING' AND v_role = 'PICKER' THEN
    UPDATE orders SET status = 'PICKING'
    WHERE order_id = p_order_id AND store_id = v_store AND status = 'CONFIRMED';
    SET v_rows = ROW_COUNT();
  ELSEIF p_new_status = 'OUT_FOR_DELIVERY' AND v_role = 'COURIER' THEN
    UPDATE orders SET status = 'OUT_FOR_DELIVERY', courier_id = p_staff_id
    WHERE order_id = p_order_id AND store_id = v_store AND status = 'PICKING';
    SET v_rows = ROW_COUNT();
  ELSEIF p_new_status = 'DELIVERED' AND v_role = 'COURIER' THEN
    UPDATE orders SET status = 'DELIVERED', delivered_at = NOW()
    WHERE order_id = p_order_id AND courier_id = p_staff_id AND status = 'OUT_FOR_DELIVERY';
    SET v_rows = ROW_COUNT();
  END IF;
  IF v_rows = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-07: this staff member cannot apply this transition';
  END IF;
END$$

-- BR-06: expire unpaid orders and return their stock.
CREATE PROCEDURE sp_expire_orders()
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  SET @app_user_id = NULL;
  DROP TEMPORARY TABLE IF EXISTS tmp_expired;
  CREATE TEMPORARY TABLE tmp_expired (order_id BIGINT UNSIGNED PRIMARY KEY);
  START TRANSACTION;
  INSERT INTO tmp_expired
  SELECT order_id FROM orders
  WHERE status = 'PENDING_PAYMENT' AND payment_deadline < NOW() FOR UPDATE;
  UPDATE inventory i
  JOIN (SELECT o.store_id, oi.product_id, SUM(oi.quantity) AS qty
        FROM tmp_expired t
        JOIN orders o ON o.order_id = t.order_id
        JOIN order_items oi ON oi.order_id = t.order_id
        GROUP BY o.store_id, oi.product_id) b
    ON b.store_id = i.store_id AND b.product_id = i.product_id
  SET i.stock_qty = i.stock_qty + b.qty;
  UPDATE orders o JOIN tmp_expired t ON t.order_id = o.order_id SET o.status = 'EXPIRED';
  COMMIT;
  DROP TEMPORARY TABLE tmp_expired;
END$$

-- KVKK erasure: anonymize, never delete (orders keep a RESTRICT link to the user and address).
CREATE PROCEDURE sp_anonymize_user(IN p_user_id BIGINT UNSIGNED)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  DO (SELECT user_id FROM users WHERE user_id = p_user_id FOR UPDATE);
  IF EXISTS (SELECT 1 FROM orders WHERE customer_id = p_user_id
             AND status NOT IN ('DELIVERED','CANCELLED','EXPIRED')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BR-14: user still has an order in progress';
  END IF;
  UPDATE users SET full_name = 'Deleted user', email = CONCAT('deleted-', user_id, '@invalid'),
                   phone = CONCAT('deleted-', user_id), password_hash = REPEAT('*', 60), is_active = FALSE
  WHERE user_id = p_user_id;
  DELETE FROM cart_items WHERE user_id = p_user_id;
  DELETE FROM addresses  WHERE user_id = p_user_id
    AND NOT EXISTS (SELECT 1 FROM orders o WHERE o.address_id = addresses.address_id);
  UPDATE addresses SET label = 'Deleted', address_line = 'Deleted', latitude = 0, longitude = 0
  WHERE user_id = p_user_id;
  UPDATE recipe_ratings SET comment = NULL WHERE customer_id = p_user_id;
  COMMIT;
END$$

CREATE EVENT ev_expire_orders ON SCHEDULE EVERY 1 MINUTE DO CALL sp_expire_orders()$$

DELIMITER ;
