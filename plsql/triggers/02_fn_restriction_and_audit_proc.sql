/*
================================================================================
SCRIPT      : 02_fn_restriction_and_audit_proc.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Creates autonomous audit logger (sp_log_audit_autonomous) and
              weekday/upcoming-month-holiday check function (fn_check_dml_rule).
================================================================================
*/

SET DEFINE OFF

-- 1. Autonomous Audit Logging Procedure
-- Uses PRAGMA AUTONOMOUS_TRANSACTION so DENIED attempts are committed permanently
-- even when the triggering DML statement is aborted via RAISE_APPLICATION_ERROR.
CREATE OR REPLACE PROCEDURE sp_log_audit_autonomous (
    p_table_name   IN audit_log.table_name%TYPE,
    p_operation    IN audit_log.operation_type%TYPE,
    p_record_id    IN audit_log.record_id%TYPE,
    p_result       IN audit_log.action_result%TYPE,
    p_old_val      IN audit_log.old_value%TYPE DEFAULT NULL,
    p_new_val      IN audit_log.new_value%TYPE DEFAULT NULL,
    p_reason       IN audit_log.reason_msg%TYPE DEFAULT NULL
)
IS
    PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
    INSERT INTO audit_log (
        table_name, operation_type, record_id, changed_by,
        change_timestamp, action_result, old_value, new_value, reason_msg
    )
    VALUES (
        UPPER(p_table_name), UPPER(p_operation), p_record_id, USER,
        SYSTIMESTAMP, UPPER(p_result), p_old_val, p_new_val, p_reason
    );
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
END sp_log_audit_autonomous;
/
SHOW ERRORS PROCEDURE sp_log_audit_autonomous

-- 2. Weekday & Upcoming-Month Public Holiday Check Function
-- Evaluates whether a target date falls on Monday-Friday OR on an active public
-- holiday stored in HOLIDAYS (covering current & upcoming calendar month window).
CREATE OR REPLACE FUNCTION fn_check_dml_rule (
    p_check_date IN DATE DEFAULT SYSDATE
) RETURN VARCHAR2
IS
    v_day_abbr      VARCHAR2(10);
    v_holiday_name  holidays.holiday_name%TYPE;
    v_win_start     DATE;
    v_win_end       DATE;
BEGIN
    -- Extract 3-letter English day name reliably regardless of session NLS settings
    v_day_abbr := TRIM(TO_CHAR(p_check_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH'));

    -- Rule A: Block Monday through Friday
    IF v_day_abbr IN ('MON', 'TUE', 'WED', 'THU', 'FRI') THEN
        RETURN 'DENIED|Weekday DML prohibited (' || v_day_abbr || ' ' ||
               TO_CHAR(p_check_date, 'YYYY-MM-DD') || '). Operations permitted only on Sat/Sun non-holidays.';
    END IF;

    -- Rule B: Upcoming month boundary calculation (ADD_MONTHS + LAST_DAY handles month/year rollover)
    v_win_start := TRUNC(p_check_date, 'MM');
    v_win_end   := LAST_DAY(ADD_MONTHS(TRUNC(p_check_date, 'MM'), 1));

    BEGIN
        SELECT holiday_name
        INTO v_holiday_name
        FROM holidays
        WHERE TRUNC(holiday_date) = TRUNC(p_check_date)
          AND holiday_date BETWEEN v_win_start AND v_win_end
          AND is_active = 'Y'
          AND ROWNUM = 1;

        RETURN 'DENIED|Public Holiday restriction active (' || v_holiday_name || ' on ' ||
               TO_CHAR(p_check_date, 'YYYY-MM-DD') || ').';
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            NULL;
    END;

    RETURN 'ALLOWED|Weekend non-holiday (' || v_day_abbr || ' ' || TO_CHAR(p_check_date, 'YYYY-MM-DD') || ').';
END fn_check_dml_rule;
/
SHOW ERRORS FUNCTION fn_check_dml_rule
