/*
================================================================================
SCRIPT      : phase4_test_queries.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Validation queries demonstrating multi-table JOINs, GROUP BY
              aggregations, correlated/scalar SUBQUERIES, and all 4 views.
================================================================================
*/

SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100

PROMPT ========================================================================
PROMPT QUERY 1: MULTI-TABLE JOIN (Egg Production + Diet + Hen Performance)
PROMPT ========================================================================
SELECT d.diet_id,
       d.crude_protein_pct,
       h.hen_id,
       COUNT(ep.production_id) AS weeks_observed,
       SUM(ep.eggs_laid) AS total_eggs,
       ROUND(AVG(ep.body_weight_g), 1) AS avg_bw_g
FROM diet d
JOIN hen h ON d.diet_id = h.diet_id
JOIN egg_production ep ON h.hen_id = ep.hen_id
GROUP BY d.diet_id, d.crude_protein_pct, h.hen_id
ORDER BY total_eggs DESC
FETCH FIRST 10 ROWS ONLY;

PROMPT ========================================================================
PROMPT QUERY 2: GROUP BY AGGREGATION (Damaged vs Intact Eggs by Diet)
PROMPT ========================================================================
SELECT h.diet_id,
       COUNT(*) AS total_clutch_eggs,
       SUM(CASE WHEN c.is_damaged_flag = 'Y' THEN 1 ELSE 0 END) AS damaged_eggs,
       ROUND(AVG(c.egg_weight_g), 2) AS avg_intact_egg_wt_g
FROM clutch_observation c
JOIN hen h ON c.hen_id = h.hen_id
GROUP BY h.diet_id
ORDER BY h.diet_id;

PROMPT ========================================================================
PROMPT QUERY 3: SUBQUERY (Customers Spending Above Average Order Value)
PROMPT ========================================================================
SELECT c.customer_id,
       c.customer_name,
       c.district,
       so.order_id,
       so.total_amount_rwf
FROM customer c
JOIN sales_order so ON c.customer_id = so.customer_id
WHERE so.total_amount_rwf > (
    SELECT AVG(total_amount_rwf) FROM sales_order WHERE order_status = 'COMPLETED'
)
ORDER BY so.total_amount_rwf DESC
FETCH FIRST 10 ROWS ONLY;

PROMPT ========================================================================
PROMPT QUERY 4: QUERYING ALL FOUR VIEWS
PROMPT ========================================================================
SELECT * FROM vw_diet_production_summary ORDER BY diet_id;

SELECT * FROM vw_flock_egg_sales_report FETCH FIRST 8 ROWS ONLY;

SELECT * FROM vw_daily_sales_summary_ro ORDER BY sale_day DESC FETCH FIRST 8 ROWS ONLY;

SELECT COUNT(*) AS active_hens_in_chk_view FROM vw_active_hens_chk;
