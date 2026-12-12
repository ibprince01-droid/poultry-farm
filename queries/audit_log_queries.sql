/*
================================================================================
SCRIPT      : audit_log_queries.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Security monitoring queries inspecting ALLOWED vs DENIED attempts
              in AUDIT_LOG, user breakdowns, and upcoming public holidays.
================================================================================
*/

SET DEFINE OFF
SET LINESIZE 220
SET PAGESIZE 100

COLUMN table_name FORMAT A20
COLUMN operation_type FORMAT A14
COLUMN record_id FORMAT A18
COLUMN changed_by FORMAT A15
COLUMN action_result FORMAT A10
COLUMN reason_msg FORMAT A55
COLUMN ts FORMAT A22

PROMPT ========================================================================
PROMPT 1. ALL RECENT AUDIT LOG ENTRIES (ALLOWED & DENIED)
PROMPT ========================================================================
SELECT log_id,
       table_name,
       operation_type,
       record_id,
       changed_by,
       TO_CHAR(change_timestamp, 'YYYY-MM-DD HH24:MI:SS') AS ts,
       action_result,
       reason_msg
FROM audit_log
ORDER BY log_id DESC
FETCH FIRST 25 ROWS ONLY;

PROMPT ========================================================================
PROMPT 2. SUMMARY OF ALLOWED VS DENIED ATTEMPTS BY USER AND TABLE
PROMPT ========================================================================
SELECT changed_by,
       table_name,
       operation_type,
       action_result,
       COUNT(*) AS attempt_count
FROM audit_log
GROUP BY changed_by, table_name, operation_type, action_result
ORDER BY action_result DESC, attempt_count DESC;

PROMPT ========================================================================
PROMPT 3. UPCOMING MONTH PUBLIC HOLIDAYS
PROMPT ========================================================================
SELECT holiday_id,
       TO_CHAR(holiday_date, 'YYYY-MM-DD (DAY)') AS holiday_date,
       holiday_name
FROM holidays
WHERE holiday_date BETWEEN TRUNC(SYSDATE, 'MM') AND LAST_DAY(ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1))
  AND is_active = 'Y'
ORDER BY holiday_date;
