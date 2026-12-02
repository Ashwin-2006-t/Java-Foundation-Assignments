
-- ============================================
-- cursor.sql
-- Set 3: Telecom Low-Balance Follow-up
-- ============================================

USE telecom_low_balance;

DELIMITER $$

-- ============================================
-- 1. Cursor procedure
--    Insert notification for each subscriber
--    whose balance is below 50 units.
-- ============================================

DROP PROCEDURE IF EXISTS sp_low_balance_notifications_cursor$$

CREATE PROCEDURE sp_low_balance_notifications_cursor()
BEGIN
    DECLARE v_subscriber_id INT;
    DECLARE v_done INT DEFAULT 0;

    -- Cursor selects eligible prepaid subscribers.
    DECLARE subscriber_cursor CURSOR FOR
        SELECT subscriber_id
        FROM subscribers
        WHERE subscriber_type = 'PREPAID'
          AND subscriber_status = 'ACTIVE'
          AND current_balance < 50
          AND NOT EXISTS (
              SELECT 1
              FROM low_balance_notifications n
              WHERE n.subscriber_id = subscribers.subscriber_id
                AND DATE(n.notification_date) = CURDATE()
          );

    -- Detect when no more rows are available.
    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_done = 1;

    -- Roll back if another SQL error occurs.
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    OPEN subscriber_cursor;

    subscriber_loop: LOOP

        FETCH subscriber_cursor INTO v_subscriber_id;

        IF v_done = 1 THEN
            LEAVE subscriber_loop;
        END IF;

        INSERT INTO low_balance_notifications
        (
            subscriber_id,
            notification_message
        )
        VALUES
        (
            v_subscriber_id,
            'Your prepaid balance is below 50 units. Please recharge.'
        );

    END LOOP;

    CLOSE subscriber_cursor;

    COMMIT;
END$$

DELIMITER ;

-- ============================================
-- 2. Cursor execution and timing
-- ============================================

-- Clear previous test notifications.
DELETE FROM low_balance_notifications;

SET @cursor_start = NOW(6);

CALL sp_low_balance_notifications_cursor();

SET @cursor_end = NOW(6);

SET @cursor_time =
    TIMESTAMPDIFF(MICROSECOND, @cursor_start, @cursor_end);

SELECT
    @cursor_time AS cursor_execution_time_microseconds;

-- Check cursor notifications.
SELECT *
FROM low_balance_notifications
ORDER BY notification_id;


-- ============================================
-- 3. Set-based execution and timing
-- ============================================

-- Clear cursor results so both methods
-- process the same eligible subscribers.
DELETE FROM low_balance_notifications;

SET @set_start = NOW(6);

START TRANSACTION;

INSERT INTO low_balance_notifications
(
    subscriber_id,
    notification_message
)
SELECT
    s.subscriber_id,
    'Your prepaid balance is below 50 units. Please recharge.'
FROM subscribers s
WHERE s.subscriber_type = 'PREPAID'
  AND s.subscriber_status = 'ACTIVE'
  AND s.current_balance < 50
  AND NOT EXISTS (
      SELECT 1
      FROM low_balance_notifications n
      WHERE n.subscriber_id = s.subscriber_id
        AND DATE(n.notification_date) = CURDATE()
  );

COMMIT;

SET @set_end = NOW(6);

SET @set_time =
    TIMESTAMPDIFF(MICROSECOND, @set_start, @set_end);

SELECT
    @set_time AS set_based_execution_time_microseconds;


-- ============================================
-- 4. Compare both execution times
-- ============================================

SELECT
    @cursor_time AS cursor_time_microseconds,
    @set_time AS set_based_time_microseconds,
    CASE
        WHEN @cursor_time > @set_time
            THEN 'Set-based approach was faster'
        WHEN @cursor_time < @set_time
            THEN 'Cursor approach was faster'
        ELSE 'Both took the same measured time'
    END AS comparison_result;


-- ============================================
-- 5. Verify final notification records
-- ============================================

SELECT
    n.notification_id,
    s.subscriber_name,
    s.current_balance,
    n.notification_message,
    n.notification_date
FROM low_balance_notifications n
JOIN subscribers s
    ON n.subscriber_id = s.subscriber_id
ORDER BY n.notification_id;
