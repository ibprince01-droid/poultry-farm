/*
================================================================================
SCRIPT      : 03_indexes.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Creates indexes on all Foreign Keys, frequently filtered columns,
              a composite index, and a function-based unique index inside the
              POULTRY_IDX tablespace, with EXPLAIN PLAN before/after comparison.
================================================================================
*/

SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100

-- ============================================================================
-- STEP 1: EXPLAIN PLAN BEFORE ADDING INDEX ON CLUTCH_OBSERVATION(hen_id, week_no)
-- ============================================================================
PROMPT === EXECUTION PLAN BEFORE INDEX (FULL TABLE SCAN EXPECTED) ===
EXPLAIN PLAN FOR
SELECT hen_id, week_no, COUNT(*) AS eggs_in_clutch, AVG(egg_weight_g) AS avg_wt
FROM clutch_observation
WHERE hen_id = 1401 AND week_no = 25
GROUP BY hen_id, week_no;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY());

-- ============================================================================
-- STEP 2: FOREIGN KEY INDEXES (All stored in POULTRY_IDX tablespace)
-- ============================================================================

-- Justification: Prevents full table locks on HEN when deleting or updating parent DIET rows and speeds up flock-by-diet joins.
CREATE INDEX idx_hen_diet_id ON hen(diet_id) TABLESPACE poultry_idx;

-- Justification: Accelerates joins between FEED_INTAKE and DIET for feed conversion ratio (FCR) reporting.
CREATE INDEX idx_feed_intake_diet_id ON feed_intake(diet_id) TABLESPACE poultry_idx;

-- Justification: Eliminates full scans on EGG_PRODUCTION when deleting a bird (ON DELETE CASCADE) or querying a bird's laying curve.
CREATE INDEX idx_egg_prod_hen_id ON egg_production(hen_id) TABLESPACE poultry_idx;

-- Justification: Prevents locking CLUTCH_OBSERVATION on hen deletion and speeds up individual bird clutch lookups.
CREATE INDEX idx_clutch_obs_hen_id ON clutch_observation(hen_id) TABLESPACE poultry_idx;

-- Justification: Speeds up customer order history lookups and protects CUSTOMER deletes via FK checks.
CREATE INDEX idx_sales_order_customer_id ON sales_order(customer_id) TABLESPACE poultry_idx;

-- Justification: Prevents full table scan on ORDER_ITEM when a SALES_ORDER is deleted via ON DELETE CASCADE.
CREATE INDEX idx_order_item_order_id ON order_item(order_id) TABLESPACE poultry_idx;

-- Justification: Speeds up product sales volume aggregations and FK validation against PRODUCT_INVENTORY.
CREATE INDEX idx_order_item_product_id ON order_item(product_id) TABLESPACE poultry_idx;

-- Justification: Accelerates payment settlement lookups per order invoice and protects SALES_ORDER parent deletes.
CREATE INDEX idx_payment_order_id ON payment(order_id) TABLESPACE poultry_idx;

-- ============================================================================
-- STEP 3: QUERY-OPTIMIZATION, COMPOSITE & FUNCTION-BASED INDEXES
-- ============================================================================

-- Composite Index
-- Justification: Optimizes range and point lookups filtering by both hen_id and week_no in laying-cycle analytics.
CREATE INDEX idx_clutch_obs_hen_week ON clutch_observation(hen_id, week_no) TABLESPACE poultry_idx;

-- Composite Index for Sales Reporting (WHERE order_status + ORDER BY order_date)
-- Justification: Speeds up dashboard queries filtering completed/pending orders sorted by date.
CREATE INDEX idx_sales_order_status_date ON sales_order(order_status, order_date) TABLESPACE poultry_idx;

-- Function-Based Unique Index (Case-Insensitive Customer Name Lookup)
-- Justification: Enables case-insensitive searches (WHERE UPPER(customer_name) = ...) while guaranteeing unique business names.
CREATE UNIQUE INDEX idx_customer_upper_name ON customer(UPPER(customer_name)) TABLESPACE poultry_idx;

-- Performance Index on Audit Log Timestamp & Result
-- Justification: Speeds up security monitoring queries filtering DENIED attempts by timestamp.
CREATE INDEX idx_audit_log_res_ts ON audit_log(action_result, change_timestamp) TABLESPACE poultry_idx;

-- ============================================================================
-- STEP 4: EXPLAIN PLAN AFTER ADDING INDEXES (INDEX RANGE SCAN EXPECTED)
-- ============================================================================
PROMPT === EXECUTION PLAN AFTER INDEX (INDEX RANGE SCAN EXPECTED) ===
EXPLAIN PLAN FOR
SELECT hen_id, week_no, COUNT(*) AS eggs_in_clutch, AVG(egg_weight_g) AS avg_wt
FROM clutch_observation
WHERE hen_id = 1401 AND week_no = 25
GROUP BY hen_id, week_no;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY());

-- ============================================================================
-- STEP 5: VERIFY ALL INDEXES ARE STORED IN POULTRY_IDX
-- ============================================================================
COLUMN index_name FORMAT A30
COLUMN table_name FORMAT A22
COLUMN index_type FORMAT A24
COLUMN tablespace_name FORMAT A15
COLUMN uniqueness FORMAT A10

SELECT index_name, table_name, index_type, uniqueness, tablespace_name, status
FROM all_indexes
WHERE owner = SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')
  AND index_name LIKE 'IDX_%'
ORDER BY table_name, index_name;
