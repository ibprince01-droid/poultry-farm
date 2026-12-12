/*
================================================================================
SCRIPT      : 10_validation.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Compares staging vs target table row counts, verifies zero orphan
              child rows across all FKs, and confirms all constraints remain
              ENABLED and VALIDATED.
================================================================================
*/

SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100

PROMPT ========================================================================
PROMPT 1. STAGING VS TARGET ROW COUNT RECONCILIATION
PROMPT ========================================================================
SELECT 'STG_EGG_CURVES -> EGG_PRODUCTION' AS comparison,
       (SELECT COUNT(*) FROM stg_egg_curves) AS staging_rows,
       (SELECT COUNT(*) FROM egg_production) AS target_rows,
       (SELECT COUNT(*) FROM stg_egg_curves) - (SELECT COUNT(*) FROM egg_production) AS diff_rows
FROM dual
UNION ALL
SELECT 'STG_CLUTCHES -> CLUTCH_OBSERVATION',
       (SELECT COUNT(*) FROM stg_clutches),
       (SELECT COUNT(*) FROM clutch_observation),
       (SELECT COUNT(*) FROM stg_clutches) - (SELECT COUNT(*) FROM clutch_observation)
FROM dual
UNION ALL
SELECT 'STG_FEED_INTAKE -> FEED_INTAKE',
       (SELECT COUNT(*) FROM stg_feed_intake),
       (SELECT COUNT(*) FROM feed_intake),
       (SELECT COUNT(*) FROM stg_feed_intake) - (SELECT COUNT(*) FROM feed_intake)
FROM dual
UNION ALL
SELECT 'STG_BODY_WEIGHT (distinct birds) -> HEN',
       (SELECT COUNT(DISTINCT raw_diet || '-' || raw_hen) FROM stg_body_weight),
       (SELECT COUNT(*) FROM hen),
       (SELECT COUNT(DISTINCT raw_diet || '-' || raw_hen) FROM stg_body_weight) - (SELECT COUNT(*) FROM hen)
FROM dual;

PROMPT ========================================================================
PROMPT 2. ORPHAN CHILD ROW CHECK (ALL COUNTS MUST BE 0)
PROMPT ========================================================================
SELECT 'HEN without valid DIET' AS orphan_check, COUNT(*) AS orphan_count
FROM hen h WHERE h.diet_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM diet d WHERE d.diet_id = h.diet_id)
UNION ALL
SELECT 'FEED_INTAKE without valid DIET', COUNT(*)
FROM feed_intake f WHERE NOT EXISTS (SELECT 1 FROM diet d WHERE d.diet_id = f.diet_id)
UNION ALL
SELECT 'EGG_PRODUCTION without valid HEN', COUNT(*)
FROM egg_production e WHERE NOT EXISTS (SELECT 1 FROM hen h WHERE h.hen_id = e.hen_id)
UNION ALL
SELECT 'CLUTCH_OBSERVATION without valid HEN', COUNT(*)
FROM clutch_observation c WHERE NOT EXISTS (SELECT 1 FROM hen h WHERE h.hen_id = c.hen_id)
UNION ALL
SELECT 'SALES_ORDER without valid CUSTOMER', COUNT(*)
FROM sales_order s WHERE NOT EXISTS (SELECT 1 FROM customer c WHERE c.customer_id = s.customer_id)
UNION ALL
SELECT 'ORDER_ITEM without valid SALES_ORDER', COUNT(*)
FROM order_item o WHERE NOT EXISTS (SELECT 1 FROM sales_order s WHERE s.order_id = o.order_id)
UNION ALL
SELECT 'ORDER_ITEM without valid PRODUCT_INVENTORY', COUNT(*)
FROM order_item o WHERE NOT EXISTS (SELECT 1 FROM product_inventory p WHERE p.product_id = o.product_id)
UNION ALL
SELECT 'PAYMENT without valid SALES_ORDER', COUNT(*)
FROM payment p WHERE NOT EXISTS (SELECT 1 FROM sales_order s WHERE s.order_id = p.order_id);

PROMPT ========================================================================
PROMPT 3. CONSTRAINT INTEGRITY SUMMARY (ANY DISABLED OR NOT VALIDATED?)
PROMPT ========================================================================
SELECT status, validated, COUNT(*) AS constraint_count
FROM all_constraints
WHERE owner = SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')
  AND table_name IN (
    'DIET','HEN','FEED_INTAKE','EGG_PRODUCTION','CLUTCH_OBSERVATION',
    'PRODUCT_INVENTORY','CUSTOMER','SALES_ORDER','ORDER_ITEM','PAYMENT',
    'APP_CONFIG','AUDIT_LOG'
  )
GROUP BY status, validated;
