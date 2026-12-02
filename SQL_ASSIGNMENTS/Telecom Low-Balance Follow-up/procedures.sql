
-- ============================================
-- procedures.sql
-- Set 3: Telecom Low-Balance Follow-up
-- ============================================

USE telecom_low_balance;

DELIMITER $$

-- ============================================
-- 1. Function: validity days remaining
-- ============================================

DROP FUNCTION IF EXISTS fn_validity_days_left$$

CREATE FUNCTION fn_validity_days_left(
    p_validity_expiry DATE
)
RETURNS INT
DETERMINISTIC
BEGIN
    DECLARE v_days INT;

    IF p_validity_expiry IS NULL THEN
        RETURN NULL;
    END IF;

    SET v_days = DATEDIFF(p_validity_expiry, CURDATE());

    -- Return zero for expired validity.
    IF v_days < 0 THEN
        SET v_days = 0;
    END IF;

    RETURN v_days;
END$$


-- ============================================
-- 2. Procedure: recharge subscriber
-- IN: subscriber ID, plan ID, recharge amount
-- OUT: new balance
-- ============================================

DROP PROCEDURE IF EXISTS sp_recharge$$

CREATE PROCEDURE sp_recharge(
    IN p_subscriber_id INT,
    IN p_plan_id INT,
    IN p_amount DECIMAL(10,2),
    OUT p_new_balance DECIMAL(10,2)
)
BEGIN
    DECLARE v_subscriber_count INT DEFAULT 0;
    DECLARE v_plan_count INT DEFAULT 0;
    DECLARE v_subscriber_type VARCHAR(20);
    DECLARE v_subscriber_status VARCHAR(20);
    DECLARE v_old_balance DECIMAL(10,2);
    DECLARE v_new_balance DECIMAL(10,2);
    DECLARE v_old_validity DATE;
    DECLARE v_plan_amount DECIMAL(10,2);
    DECLARE v_validity_days INT;
    DECLARE v_plan_active BOOLEAN;
    DECLARE v_new_validity DATE;

    -- Handle SQL errors and business-rule SIGNAL errors.
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_new_balance = NULL;

    START TRANSACTION;

    -- Check whether subscriber exists.
    SELECT COUNT(*)
    INTO v_subscriber_count
    FROM subscribers
    WHERE subscriber_id = p_subscriber_id;

    IF v_subscriber_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Subscriber does not exist';
    END IF;

    -- Lock subscriber row and retrieve current details.
    SELECT
        subscriber_type,
        subscriber_status,
        current_balance,
        validity_expiry
    INTO
        v_subscriber_type,
        v_subscriber_status,
        v_old_balance,
        v_old_validity
    FROM subscribers
    WHERE subscriber_id = p_subscriber_id
    FOR UPDATE;

    -- Only active prepaid subscribers can recharge.
    IF v_subscriber_type <> 'PREPAID'
       OR v_subscriber_status <> 'ACTIVE' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only active prepaid subscribers can recharge';
    END IF;

    -- Validate recharge amount.
    IF p_amount IS NULL OR p_amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Recharge amount must be greater than zero';
    END IF;

    -- Check whether plan exists.
    SELECT COUNT(*)
    INTO v_plan_count
    FROM recharge_plans
    WHERE plan_id = p_plan_id;

    IF v_plan_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Recharge plan does not exist';
    END IF;

    -- Lock and retrieve plan details.
    SELECT
        recharge_amount,
        validity_days,
        is_active
    INTO
        v_plan_amount,
        v_validity_days,
        v_plan_active
    FROM recharge_plans
    WHERE plan_id = p_plan_id
    FOR UPDATE;

    -- Plan must be active.
    IF v_plan_active = FALSE THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Selected recharge plan is inactive';
    END IF;

    -- Amount must match the selected plan amount.
    IF p_amount <> v_plan_amount THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Recharge amount does not match selected plan';
    END IF;

    -- Calculate new balance.
    SET v_new_balance = v_old_balance + p_amount;

    -- Extend validity from the later of today or old expiry.
    SET v_new_validity =
        DATE_ADD(
            GREATEST(COALESCE(v_old_validity, CURDATE()), CURDATE()),
            INTERVAL v_validity_days DAY
        );

    -- Update subscriber balance and validity.
    UPDATE subscribers
    SET current_balance = v_new_balance,
        validity_expiry = v_new_validity
    WHERE subscriber_id = p_subscriber_id;

    -- Insert recharge history.
    INSERT INTO recharge_history
    (
        subscriber_id,
        plan_id,
        recharge_amount,
        balance_before,
        balance_after
    )
    VALUES
    (
        p_subscriber_id,
        p_plan_id,
        p_amount,
        v_old_balance,
        v_new_balance
    );

    -- Return updated balance to caller.
    SET p_new_balance = v_new_balance;

    COMMIT;
END$$

DELIMITER ;

-- ============================================
-- 3. Use function in a validity report
-- ============================================

SELECT
    subscriber_id,
    subscriber_name,
    current_balance,
    validity_expiry,
    fn_validity_days_left(validity_expiry) AS validity_days_left
FROM vw_prepaid_subscribers
ORDER BY subscriber_id;

-- ============================================
-- 4. Test successful recharge
-- Subscriber 1 has balance 25.
-- Basic Plan adds 100.
-- Expected new balance = 125.
-- ============================================

SET @new_balance = 0;

CALL sp_recharge(1, 1, 100.00, @new_balance);

SELECT @new_balance AS new_balance;

-- Verify subscriber balance and validity.
SELECT
    subscriber_id,
    subscriber_name,
    current_balance,
    validity_expiry
FROM subscribers
WHERE subscriber_id = 1;

-- Verify recharge history.
SELECT *
FROM recharge_history
WHERE subscriber_id = 1
ORDER BY recharge_id DESC;

-- ============================================
-- 5. Test error handling
-- These calls should raise business errors.
-- Run each test separately.
-- ============================================

-- Invalid amount:
-- CALL sp_recharge(1, 1, -100.00, @new_balance);

-- Amount does not match plan:
-- CALL sp_recharge(1, 1, 199.00, @new_balance);

-- Inactive plan:
-- CALL sp_recharge(1, 4, 50.00, @new_balance);

-- Postpaid subscriber:
-- CALL sp_recharge(4, 1, 100.00, @new_balance);

-- Missing subscriber:
-- CALL sp_recharge(999, 1, 100.00, @new_balance);
