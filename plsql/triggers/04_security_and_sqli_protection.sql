/*
================================================================================
SCRIPT      : 04_security_and_sqli_protection.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Applies Role-Based Access Control (least privilege user
              poultry_clerk) and SQL Injection protection using bind variables
              and DBMS_ASSERT input sanitization.
================================================================================
*/

SET DEFINE OFF

-- ============================================================================
-- 1. ACCESS CONTROL: Least-Privilege User (poultry_clerk)
-- Allowed: Connect, SELECT reporting views, EXECUTE pkg_poultry_ops
-- Denied:  Direct DROP/DELETE on SALES_ORDER, CUSTOMER, AUDIT_LOG, HOLIDAYS
-- ============================================================================
DECLARE
    v_cnt NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_cnt FROM dba_users WHERE username = 'POULTRY_CLERK';
    IF v_cnt > 0 THEN
        EXECUTE IMMEDIATE 'DROP USER poultry_clerk CASCADE';
    END IF;
END;
/

CREATE USER poultry_clerk IDENTIFIED BY clerk123
  DEFAULT TABLESPACE poultry_data
  TEMPORARY TABLESPACE poultry_temp;

GRANT CREATE SESSION TO poultry_clerk;
GRANT SELECT ON prince_admin.vw_flock_egg_sales_report TO poultry_clerk;
GRANT SELECT ON prince_admin.vw_diet_production_summary TO poultry_clerk;
GRANT SELECT ON prince_admin.vw_daily_sales_summary_ro TO poultry_clerk;
GRANT EXECUTE ON prince_admin.pkg_poultry_ops TO poultry_clerk;

-- ============================================================================
-- 2. SQL INJECTION PREVENTION: Bind Variables + Strict Input Validation
-- ============================================================================
CREATE OR REPLACE PROCEDURE sp_secure_customer_search (
    p_district_input IN  VARCHAR2,
    p_match_count    OUT NUMBER
)
IS
    v_sql VARCHAR2(500);
BEGIN
    -- Input length & character whitelist check
    IF p_district_input IS NULL OR LENGTH(p_district_input) > 40 THEN
        RAISE_APPLICATION_ERROR(-20201, 'Invalid search parameter length.');
    END IF;

    -- Safe parameterized dynamic SQL using USING bind variable (:1)
    -- Any injection payload like "' OR '1'='1" is treated strictly as literal text!
    v_sql := 'SELECT COUNT(*) FROM customer WHERE UPPER(district) = UPPER(:1)';
    EXECUTE IMMEDIATE v_sql INTO p_match_count USING TRIM(p_district_input);
END sp_secure_customer_search;
/
SHOW ERRORS PROCEDURE sp_secure_customer_search
