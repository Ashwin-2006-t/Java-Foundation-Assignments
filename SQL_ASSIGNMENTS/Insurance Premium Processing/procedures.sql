
-- ============================================
-- procedures.sql
-- Set 2: Insurance Premium Processing
-- ============================================

USE insurance_premium_processing;

DELIMITER $$

-- ============================================
-- 1. Stored function:
--    Apply 10% discount if policy has no claims.
-- ============================================

DROP FUNCTION IF EXISTS fn_premium_with_no_claim_discount$$

CREATE FUNCTION fn_premium_with_no_claim_discount(
    p_policy_id INT,
    p_base_premium DECIMAL(10,2)
)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_claim_count INT DEFAULT 0;
    DECLARE v_final_premium DECIMAL(10,2);

    SELECT COUNT(*)
    INTO v_claim_count
    FROM claims
    WHERE policy_id = p_policy_id
      AND claim_status <> 'REJECTED';

    IF v_claim_count = 0 THEN
        SET v_final_premium = p_base_premium * 0.90;
    ELSE
        SET v_final_premium = p_base_premium;
    END IF;

    RETURN ROUND(v_final_premium, 2);
END$$


-- ============================================
-- 2. Stored procedure:
--    Renew an active policy without pending claim.
--    Uses a transaction and EXIT HANDLER.
-- ============================================

DROP PROCEDURE IF EXISTS sp_renew_policy$$

CREATE PROCEDURE sp_renew_policy(
    IN p_policy_id INT
)
BEGIN
    DECLARE v_policy_status VARCHAR(20);
    DECLARE v_base_premium DECIMAL(10,2);
    DECLARE v_old_premium DECIMAL(10,2);
    DECLARE v_new_premium DECIMAL(10,2);
    DECLARE v_old_renewal_date DATE;
    DECLARE v_new_renewal_date DATE;
    DECLARE v_pending_claims INT DEFAULT 0;

    -- Roll back if any SQL error occurs.
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Lock and retrieve the policy.
    SELECT
        policy_status,
        base_premium,
        renewal_date
    INTO
        v_policy_status,
        v_base_premium,
        v_old_renewal_date
    FROM policies
    WHERE policy_id = p_policy_id
    FOR UPDATE;

    SET v_old_premium = v_base_premium;

    -- Validate policy status.
    IF v_policy_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Policy does not exist';
    END IF;

    IF v_policy_status <> 'ACTIVE' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only active policies can be renewed';
    END IF;

    -- Check for pending claims.
    SELECT COUNT(*)
    INTO v_pending_claims
    FROM claims
    WHERE policy_id = p_policy_id
      AND claim_status = 'PENDING';

    IF v_pending_claims > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Policy cannot be renewed due to pending claim';
    END IF;

    -- Recalculate premium using the function.
    SET v_new_premium =
        fn_premium_with_no_claim_discount(
            p_policy_id,
            v_base_premium
        );

    -- Extend renewal date by one year.
    SET v_new_renewal_date =
        DATE_ADD(v_old_renewal_date, INTERVAL 1 YEAR);

    -- Update policy.
    UPDATE policies
    SET base_premium = v_new_premium,
        renewal_date = v_new_renewal_date,
        premium_due_date = v_new_renewal_date,
        premium_paid = FALSE,
        last_paid_date = CURDATE()
    WHERE policy_id = p_policy_id;

    -- Insert audit record.
    INSERT INTO policy_audit
    (
        policy_id,
        old_premium,
        new_premium,
        old_renewal_date,
        new_renewal_date,
        action_type,
        remarks
    )
    VALUES
    (
        p_policy_id,
        v_old_premium,
        v_new_premium,
        v_old_renewal_date,
        v_new_renewal_date,
        'POLICY RENEWAL',
        'Policy renewed successfully'
    );

    COMMIT;
END$$

DELIMITER ;

-- ============================================
-- 3. Premium report using stored function
-- ============================================

SELECT
    p.policy_id,
    p.policy_number,
    c.customer_name,
    p.base_premium AS original_premium,
    fn_premium_with_no_claim_discount(
        p.policy_id,
        p.base_premium
    ) AS premium_after_discount
FROM policies p
JOIN customers c
    ON p.customer_id = c.customer_id
ORDER BY p.policy_id;

-- ============================================
-- 4. Test successful renewal
-- Policy 2 has no pending claim.
-- Its rejected claim does not prevent renewal.
-- ============================================

CALL sp_renew_policy(2);

SELECT *
FROM policies
WHERE policy_id = 2;

SELECT *
FROM policy_audit
WHERE policy_id = 2;

-- ============================================
-- 5. Test validation failure
-- Policy 1 has a pending claim.
-- This call should raise an error.
-- ============================================

-- CALL sp_renew_policy(1);
