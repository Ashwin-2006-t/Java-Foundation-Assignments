-- =========================================================
-- FILE: procedures.sql
-- SET 1: RETAIL ORDER FULFILMENT
-- Run views.sql first.
-- =========================================================

USE retail_order_fulfilment;

DELIMITER $$


-- =========================================================
-- 1. PROCEDURE: SP_PLACE_ORDER
--
-- IN:
--   p_customer_id = customer placing the order
--   p_items       = JSON array of product_id and quantity
--
-- OUT:
--   p_order_id    = generated order number
--
-- Example JSON:
-- [
--   {"product_id": 1, "quantity": 2},
--   {"product_id": 2, "quantity": 3}
-- ]
--
-- All operations are performed in one transaction.
-- =========================================================

DROP PROCEDURE IF EXISTS sp_place_order$$

CREATE PROCEDURE sp_place_order(
    IN p_customer_id INT,
    IN p_items JSON,
    OUT p_order_id INT
)
BEGIN
    DECLARE v_invalid_count INT DEFAULT 0;
    DECLARE v_expected_products INT DEFAULT 0;
    DECLARE v_updated_products INT DEFAULT 0;

    -- Roll back the entire transaction if any SQL error occurs.
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_order_id = NULL;

    START TRANSACTION;

    -- Validate the customer.
    IF NOT EXISTS (
        SELECT 1
        FROM customers
        WHERE customer_id = p_customer_id
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid customer ID';
    END IF;

    -- Validate that the JSON input is a non-empty array.
    IF p_items IS NULL
       OR JSON_TYPE(p_items) <> 'ARRAY'
       OR JSON_LENGTH(p_items) = 0 THEN

        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Order items must be a non-empty JSON array';
    END IF;

    -- Validate positive quantities and product availability.
    SELECT COUNT(*)
    INTO v_invalid_count
    FROM (
        SELECT
            jt.product_id,
            SUM(jt.quantity) AS required_quantity
        FROM JSON_TABLE(
            p_items,
            '$[*]'
            COLUMNS (
                product_id INT PATH '$.product_id',
                quantity INT PATH '$.quantity'
            )
        ) AS jt
        GROUP BY jt.product_id
    ) AS requested
    LEFT JOIN products p
        ON requested.product_id = p.product_id
    WHERE p.product_id IS NULL
       OR requested.required_quantity <= 0
       OR p.stock_quantity < requested.required_quantity;

    IF v_invalid_count > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid product or insufficient stock';
    END IF;

    -- Count the distinct products requested.
    SELECT COUNT(*)
    INTO v_expected_products
    FROM (
        SELECT jt.product_id
        FROM JSON_TABLE(
            p_items,
            '$[*]'
            COLUMNS (
                product_id INT PATH '$.product_id',
                quantity INT PATH '$.quantity'
            )
        ) AS jt
        GROUP BY jt.product_id
    ) AS requested_products;

    -- Reduce stock. The condition protects against stock
    -- becoming insufficient between validation and update.
    UPDATE products p
    INNER JOIN (
        SELECT
            jt.product_id,
            SUM(jt.quantity) AS required_quantity
        FROM JSON_TABLE(
            p_items,
            '$[*]'
            COLUMNS (
                product_id INT PATH '$.product_id',
                quantity INT PATH '$.quantity'
            )
        ) AS jt
        GROUP BY jt.product_id
    ) AS requested
        ON p.product_id = requested.product_id
    SET p.stock_quantity =
        p.stock_quantity - requested.required_quantity
    WHERE p.stock_quantity >= requested.required_quantity;

    SET v_updated_products = ROW_COUNT();

    IF v_updated_products <> v_expected_products THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Stock changed or became insufficient';
    END IF;

    -- Insert the order header.
    INSERT INTO orders (
        customer_id,
        order_date,
        order_status
    )
    VALUES (
        p_customer_id,
        NOW(),
        'PENDING'
    );

    SET p_order_id = LAST_INSERT_ID();

    -- Insert all order lines.
    INSERT INTO order_items (
        order_id,
        product_id,
        quantity,
        unit_price
    )
    SELECT
        p_order_id,
        jt.product_id,
        jt.quantity,
        p.selling_price
    FROM JSON_TABLE(
        p_items,
        '$[*]'
        COLUMNS (
            product_id INT PATH '$.product_id',
            quantity INT PATH '$.quantity'
        )
    ) AS jt
    INNER JOIN products p
        ON jt.product_id = p.product_id;

    COMMIT;
END$$


-- =========================================================
-- 2. FUNCTION: FN_ORDER_TOTAL_WITH_TAX
--
-- Calculates the order total including tax.
-- Example tax rate: 0.18 means 18%.
-- =========================================================

DROP FUNCTION IF EXISTS fn_order_total_with_tax$$

CREATE FUNCTION fn_order_total_with_tax(
    p_order_id INT,
    p_tax_rate DECIMAL(5,4)
)
RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
    DECLARE v_order_total DECIMAL(12,2) DEFAULT 0;

    SELECT COALESCE(
        SUM(quantity * unit_price),
        0
    )
    INTO v_order_total
    FROM order_items
    WHERE order_id = p_order_id;

    RETURN ROUND(
        v_order_total * (1 + p_tax_rate),
        2
    );
END$$


-- =========================================================
-- 3. PROCEDURE: SP_VALIDATE_STOCK
--
-- Demonstrates SIGNAL SQLSTATE '45000'.
-- The caller receives a custom business error when
-- the requested quantity exceeds available stock.
-- =========================================================

DROP PROCEDURE IF EXISTS sp_validate_stock$$

CREATE PROCEDURE sp_validate_stock(
    IN p_product_id INT,
    IN p_quantity INT
)
BEGIN
    DECLARE v_stock INT DEFAULT NULL;

    SELECT stock_quantity
    INTO v_stock
    FROM products
    WHERE product_id = p_product_id;

    IF v_stock IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Product does not exist';

    ELSEIF p_quantity <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Quantity must be greater than zero';

    ELSEIF v_stock < p_quantity THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient stock for requested quantity';
    END IF;

    SELECT 'Stock is available' AS validation_message;
END$$

DELIMITER ;


-- =========================================================
-- 4. TEST SP_PLACE_ORDER
-- =========================================================

SET @new_order_id = NULL;

CALL sp_place_order(
    1,
    JSON_ARRAY(
        JSON_OBJECT('product_id', 1, 'quantity', 2),
        JSON_OBJECT('product_id', 2, 'quantity', 3)
    ),
    @new_order_id
);

-- Display the generated order number.
SELECT @new_order_id AS generated_order_number;

-- Display the newly created order.
SELECT *
FROM vw_order_summary
WHERE order_id = @new_order_id;

-- Display its order lines.
SELECT *
FROM order_items
WHERE order_id = @new_order_id;


-- =========================================================
-- 5. TEST STORED FUNCTION
-- 18% tax rate.
-- =========================================================

SELECT
    order_id,
    fn_order_total_with_tax(order_id, 0.18)
        AS total_with_tax
FROM orders
WHERE order_id = @new_order_id;


-- =========================================================
-- 6. DEMONSTRATE BUSINESS ERROR
-- Run this statement separately to see the error.
-- Product 3 has limited stock.
-- =========================================================

-- CALL sp_validate_stock(3, 999);

-- Expected caller error:
-- ERROR 1644 (45000):
-- Insufficient stock for requested quantity


-- =========================================================
-- 7. DEMONSTRATE TRANSACTION ROLLBACK
-- This order should fail because the requested quantity
-- exceeds available stock.
-- No order should be created and stock must remain unchanged.
-- =========================================================

-- SET @failed_order_id = NULL;
--
-- CALL sp_place_order(
--     1,
--     JSON_ARRAY(
--         JSON_OBJECT('product_id', 3, 'quantity', 999)
--     ),
--     @failed_order_id
-- );