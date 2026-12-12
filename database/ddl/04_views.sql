/*
================================================================================
SCRIPT      : 04_views.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Creates 4 purposeful views (Reporting, GROUP BY Summary,
              WITH READ ONLY protected view, and WITH CHECK OPTION view) and
              queries each view to validate output.
================================================================================
*/

SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100

-- 1. REPORTING VIEW (Joins CUSTOMER, SALES_ORDER, ORDER_ITEM, PRODUCT_INVENTORY, PAYMENT)
-- Purpose: Gives farm managers a unified, human-readable invoice and delivery report.
CREATE OR REPLACE VIEW vw_flock_egg_sales_report AS
SELECT
    so.order_id,
    so.order_date,
    so.order_status,
    c.customer_id,
    c.customer_name,
    c.district,
    pi.product_id,
    pi.product_name,
    oi.quantity,
    oi.unit_price_rwf,
    oi.line_total_rwf,
    NVL(p.amount_paid_rwf, 0) AS amount_paid_rwf,
    NVL(p.payment_mode, 'UNPAID') AS payment_mode
FROM sales_order so
JOIN customer c ON so.customer_id = c.customer_id
JOIN order_item oi ON so.order_id = oi.order_id
JOIN product_inventory pi ON oi.product_id = pi.product_id
LEFT JOIN payment p ON so.order_id = p.order_id;

-- 2. SUMMARY VIEW USING GROUP BY
-- Purpose: Summarizes biological egg production and feed intake metrics by diet protein level.
CREATE OR REPLACE VIEW vw_diet_production_summary AS
SELECT
    d.diet_id,
    d.crude_protein_pct,
    d.diet_description,
    COUNT(DISTINCT h.hen_id) AS total_hens,
    COUNT(ep.production_id) AS total_weekly_obs,
    NVL(SUM(ep.eggs_laid), 0) AS total_eggs_laid,
    ROUND(NVL(AVG(ep.eggs_laid), 0), 2) AS avg_eggs_per_week,
    ROUND(NVL(AVG(ep.body_weight_g), 0), 2) AS avg_body_weight_g
FROM diet d
LEFT JOIN hen h ON d.diet_id = h.diet_id
LEFT JOIN egg_production ep ON h.hen_id = ep.hen_id
GROUP BY d.diet_id, d.crude_protein_pct, d.diet_description;

-- 3. PROTECTED VIEW WITH READ ONLY
-- Purpose: Exposes daily sales totals per district to dashboards/analysts while strictly
--          forbidding any INSERT, UPDATE, or DELETE operations through the view.
CREATE OR REPLACE VIEW vw_daily_sales_summary_ro AS
SELECT
    TRUNC(so.order_date) AS sale_day,
    c.district,
    COUNT(DISTINCT so.order_id) AS total_orders,
    SUM(so.total_amount_rwf) AS total_revenue_rwf
FROM sales_order so
JOIN customer c ON so.customer_id = c.customer_id
WHERE so.order_status = 'COMPLETED'
GROUP BY TRUNC(so.order_date), c.district
WITH READ ONLY CONSTRAINT vw_daily_sales_ro;

-- 4. PROTECTED VIEW WITH CHECK OPTION
-- Purpose: Restricts flock clerks to viewing and managing only ACTIVE laying hens,
--          blocking any insert or update through this view that sets status != 'ACTIVE'.
CREATE OR REPLACE VIEW vw_active_hens_chk AS
SELECT hen_id, diet_id, raw_hen_no, breed_strain, initial_bw_g, status
FROM hen
WHERE status = 'ACTIVE'
WITH CHECK OPTION CONSTRAINT vw_active_hens_chk_opt;

-- Verify view metadata
COLUMN view_name FORMAT A30
COLUMN read_only FORMAT A10
SELECT view_name, read_only
FROM all_views
WHERE owner = SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')
  AND view_name LIKE 'VW_%'
ORDER BY view_name;
