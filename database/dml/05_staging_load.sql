/*
================================================================================
SCRIPT      : 05_staging_load.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Creates text-only STG_* staging tables (so zero raw rows are
              rejected on load) and loads all 12,668 verbatim records from the
              raw Hy-Line Brown datasets via 05b_staging_data.sql.
================================================================================
*/

SET DEFINE OFF
SET FEEDBACK OFF
SET LINESIZE 200
SET PAGESIZE 100

BEGIN
  FOR t IN (
    SELECT table_name FROM all_tables
    WHERE owner = SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')
      AND table_name IN (
        'STG_EGG_CURVES', 'STG_BODY_WEIGHT', 'STG_CLUTCHES', 'STG_FEED_INTAKE'
      )
  ) LOOP
    EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' PURGE';
  END LOOP;
END;
/

-- Staging Tables (All raw columns stored as VARCHAR2 text so no row is rejected)
CREATE TABLE stg_egg_curves (
    stg_row_id   NUMBER(10),
    raw_diet     VARCHAR2(50),
    raw_hen      VARCHAR2(50),
    raw_week     VARCHAR2(50),
    raw_eggs     VARCHAR2(50),
    is_dup_flag  VARCHAR2(5) DEFAULT 'N'
) TABLESPACE poultry_data;

CREATE TABLE stg_body_weight (
    stg_row_id   NUMBER(10),
    raw_diet     VARCHAR2(50),
    raw_hen      VARCHAR2(50),
    raw_week     VARCHAR2(50),
    raw_bw       VARCHAR2(50),
    is_dup_flag  VARCHAR2(5) DEFAULT 'N'
) TABLESPACE poultry_data;

CREATE TABLE stg_clutches (
    stg_row_id        NUMBER(10),
    raw_diet          VARCHAR2(50),
    raw_hen           VARCHAR2(50),
    raw_week_dec      VARCHAR2(50),
    raw_egg_wt        VARCHAR2(50),
    clean_week_no     NUMBER(3),
    clean_day_offset  NUMBER(2),
    clean_egg_wt      NUMBER(5,2),
    is_damaged_flag   VARCHAR2(5) DEFAULT 'N'
) TABLESPACE poultry_data;

CREATE TABLE stg_feed_intake (
    stg_row_id   NUMBER(10),
    raw_diet     VARCHAR2(50),
    raw_week     VARCHAR2(50),
    raw_intake   VARCHAR2(50),
    is_dup_flag  VARCHAR2(5) DEFAULT 'N'
) TABLESPACE poultry_data;

PROMPT Loading 12,668 raw records into staging tables...
@@05b_staging_data.sql

SET FEEDBACK ON

SELECT 'STG_EGG_CURVES' AS staging_table, COUNT(*) AS rows_loaded FROM stg_egg_curves
UNION ALL
SELECT 'STG_BODY_WEIGHT', COUNT(*) FROM stg_body_weight
UNION ALL
SELECT 'STG_CLUTCHES', COUNT(*) FROM stg_clutches
UNION ALL
SELECT 'STG_FEED_INTAKE', COUNT(*) FROM stg_feed_intake;
