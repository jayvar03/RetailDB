-- View, trigger, and stored procedure for retail_db

USE retail_db;

-- Order summary view
CREATE OR REPLACE VIEW vw_order_summary AS
SELECT
    o.order_id,
    o.order_date,
    c.customer_id,
    c.name AS customer_name,
    c.city,
    COALESCE(SUM(oi.quantity), 0) AS total_items,
    COALESCE(SUM(oi.quantity * oi.unit_price), 0.00) AS order_total
FROM orders AS o
INNER JOIN customers AS c
    ON o.customer_id = c.customer_id
LEFT JOIN order_items AS oi
    ON o.order_id = oi.order_id
GROUP BY
    o.order_id,
    o.order_date,
    c.customer_id,
    c.name,
    c.city;

-- Trigger: deduct stock and prevent negative inventory
DROP TRIGGER IF EXISTS trg_update_stock_before_order_item;

DELIMITER $$

CREATE TRIGGER trg_update_stock_before_order_item
BEFORE INSERT ON order_items
FOR EACH ROW
BEGIN
    DECLARE v_current_stock INT DEFAULT NULL;

    SELECT MAX(stock_quantity)
    INTO v_current_stock
    FROM products
    WHERE product_id = NEW.product_id;

    IF v_current_stock IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Product not found in inventory.';
    END IF;

    IF NEW.quantity <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Order quantity must be greater than zero.';
    END IF;

    IF v_current_stock < NEW.quantity THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient stock: order cannot cause negative inventory.';
    END IF;

    UPDATE products
    SET stock_quantity = stock_quantity - NEW.quantity
    WHERE product_id = NEW.product_id;
END$$

DELIMITER ;

-- Procedure: place a single-product order (e.g. CALL sp_place_order(1, 1, 2);)
DROP PROCEDURE IF EXISTS sp_place_order;

DELIMITER $$

CREATE PROCEDURE sp_place_order(
    IN p_customer_id INT,
    IN p_product_id  INT,
    IN p_quantity    INT
)
BEGIN
    DECLARE v_customer_exists INT DEFAULT 0;
    DECLARE v_unit_price DECIMAL(10, 2) DEFAULT NULL;
    DECLARE v_order_id INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Quantity must be greater than zero.';
    END IF;

    SELECT COUNT(*)
    INTO v_customer_exists
    FROM customers
    WHERE customer_id = p_customer_id;

    IF v_customer_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Customer does not exist.';
    END IF;

    SELECT MAX(price)
    INTO v_unit_price
    FROM products
    WHERE product_id = p_product_id;

    IF v_unit_price IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Product does not exist.';
    END IF;

    START TRANSACTION;

    INSERT INTO orders (customer_id, order_date)
    VALUES (p_customer_id, CURRENT_DATE);

    SET v_order_id = LAST_INSERT_ID();

    INSERT INTO order_items (order_id, product_id, quantity, unit_price)
    VALUES (v_order_id, p_product_id, p_quantity, v_unit_price);

    COMMIT;

    SELECT
        v_order_id AS order_id,
        p_customer_id AS customer_id,
        p_product_id AS product_id,
        p_quantity AS quantity,
        v_unit_price AS unit_price,
        (p_quantity * v_unit_price) AS total_amount,
        'Order placed successfully' AS status;
END$$

DELIMITER ;
