/*
================================================================================
SCRIPT      : 07_load_tables.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Loads cleaned data from STG_* staging tables into 3NF production
              tables (parent tables first, child tables second) and seeds
              commercial farm inventory, customers, orders, items, and payments.
================================================================================
*/

SET DEFINE OFF
SET SERVEROUTPUT ON

-- Clear transactional tables safely before loading
DELETE FROM audit_log;
DELETE FROM payment;
DELETE FROM order_item;
DELETE FROM sales_order;
DELETE FROM customer;
DELETE FROM product_inventory;
DELETE FROM clutch_observation;
DELETE FROM egg_production;
DELETE FROM feed_intake;
DELETE FROM hen;
DELETE FROM diet;
DELETE FROM app_config;
COMMIT;

-- ============================================================================
-- STEP 1: LOAD CONFIGURATION CONSTANTS
-- ============================================================================
INSERT INTO app_config (config_key, config_value, description) VALUES ('STANDARD_TRAY_EGGS', '30', 'Number of eggs per commercial sale tray');
INSERT INTO app_config (config_key, config_value, description) VALUES ('DEFAULT_REORDER_THRESHOLD', '50', 'Minimum inventory threshold before reorder warning');
INSERT INTO app_config (config_key, config_value, description) VALUES ('TAX_RATE_PCT', '0', 'Agricultural primary produce VAT exemption rate');
INSERT INTO app_config (config_key, config_value, description) VALUES ('MAX_ORDER_QTY_SINGLE', '500', 'Maximum single-line unit limit for standard validation');

-- ============================================================================
-- STEP 2: LOAD PARENT TABLE - DIET (Derived from distinct diets in staging)
-- ============================================================================
INSERT INTO diet (diet_id, crude_protein_pct, diet_description, cost_per_kg_rwf)
SELECT DISTINCT
    TO_NUMBER(raw_diet) AS diet_id,
    TO_NUMBER(raw_diet) AS crude_protein_pct,
    CASE TO_NUMBER(raw_diet)
        WHEN 14 THEN '14% CP Low-Protein Experimental Layer Ration'
        WHEN 15 THEN '15% CP Medium-Low Protein Layer Ration'
        WHEN 16 THEN '16% CP Standard Commercial Layer Ration'
        WHEN 17 THEN '17% CP High-Protein Layer Ration'
        WHEN 18 THEN '18% CP Intensive Peak-Lay Ration'
        ELSE raw_diet || '% CP Custom Ration'
    END,
    500 + (TO_NUMBER(raw_diet) * 10)
FROM stg_egg_curves
ORDER BY diet_id;

-- ============================================================================
-- STEP 3: LOAD PARENT TABLE - HEN (40 unique hens across 5 diets x 8 hens)
-- hen_id = (diet * 100) + raw_hen_no to avoid cross-diet ID collisions
-- ============================================================================
INSERT INTO hen (hen_id, diet_id, raw_hen_no, breed_strain, initial_bw_g, status)
SELECT
    (TO_NUMBER(b.raw_diet) * 100) + TO_NUMBER(b.raw_hen) AS hen_id,
    TO_NUMBER(b.raw_diet) AS diet_id,
    TO_NUMBER(b.raw_hen) AS raw_hen_no,
    'Hy-Line Brown' AS breed_strain,
    NVL(MIN(CASE WHEN TO_NUMBER(b.raw_week) = 18 THEN TO_NUMBER(b.raw_bw) END),
        AVG(TO_NUMBER(b.raw_bw))) AS initial_bw_g,
    'ACTIVE' AS status
FROM stg_body_weight b
GROUP BY TO_NUMBER(b.raw_diet), TO_NUMBER(b.raw_hen);

-- ============================================================================
-- STEP 4: LOAD CHILD TABLE - FEED_INTAKE (185 records from STG_FEED_INTAKE)
-- ============================================================================
INSERT INTO feed_intake (diet_id, week_no, daily_intake_g, recorded_date)
SELECT
    TO_NUMBER(raw_diet),
    TO_NUMBER(raw_week),
    TO_NUMBER(raw_intake),
    DATE '2026-01-01' + (TO_NUMBER(raw_week) * 7)
FROM stg_feed_intake;

-- ============================================================================
-- STEP 5: LOAD CHILD TABLE - EGG_PRODUCTION (1,395 records + joined weekly BW)
-- ============================================================================
INSERT INTO egg_production (hen_id, week_no, eggs_laid, body_weight_g, recorded_date)
SELECT
    (TO_NUMBER(e.raw_diet) * 100) + TO_NUMBER(e.raw_hen) AS hen_id,
    TO_NUMBER(e.raw_week) AS week_no,
    TO_NUMBER(e.raw_eggs) AS eggs_laid,
    TO_NUMBER(b.raw_bw) AS body_weight_g,
    DATE '2026-01-01' + (TO_NUMBER(e.raw_week) * 7) AS recorded_date
FROM stg_egg_curves e
LEFT JOIN stg_body_weight b
  ON e.raw_diet = b.raw_diet
 AND e.raw_hen  = b.raw_hen
 AND (TO_NUMBER(e.raw_week) + 17) = TO_NUMBER(b.raw_week)
WHERE e.is_dup_flag = 'N';

-- ============================================================================
-- STEP 6: LOAD CHILD TABLE - CLUTCH_OBSERVATION (9,607 cleaned records)
-- ============================================================================
INSERT INTO clutch_observation (hen_id, week_no, day_offset, egg_weight_g, is_damaged_flag)
SELECT
    (TO_NUMBER(raw_diet) * 100) + TO_NUMBER(raw_hen) AS hen_id,
    clean_week_no,
    clean_day_offset,
    clean_egg_wt,
    is_damaged_flag
FROM stg_clutches
WHERE clean_week_no IS NOT NULL;

-- ============================================================================
-- STEP 7: SEED COMMERCIAL TABLES (INVENTORY, CUSTOMERS, 120 ORDERS, ITEMS, PAYMENTS)
-- ============================================================================
INSERT INTO product_inventory VALUES ('P-EGG-LG', 'Large Brown Table Eggs', 'TABLE_EGG', 'Tray (30 eggs)', 4500, 1500, 100);
INSERT INTO product_inventory VALUES ('P-EGG-MD', 'Medium Brown Table Eggs', 'TABLE_EGG', 'Tray (30 eggs)', 4000, 1200, 100);
INSERT INTO product_inventory VALUES ('P-EGG-SM', 'Small Pullet Table Eggs', 'TABLE_EGG', 'Tray (30 eggs)', 3500, 600, 80);
INSERT INTO product_inventory VALUES ('P-FEED-16', 'Standard 16% CP Layer Feed', 'FEED', 'Bag (50 kg)', 28000, 90, 25);
INSERT INTO product_inventory VALUES ('P-BIRD-EX', 'Culled Spent Layer Hen', 'CULLED_BIRD', 'Bird', 5500, 40, 10);
INSERT INTO product_inventory VALUES ('P-MANURE', 'Organic Poultry Litter', 'MANURE', 'Bag (50 kg)', 3000, 200, 30);

INSERT INTO customer VALUES ('CUST-001', 'Kigali Mart Ltd', '0788112233', 'orders@kigalimart.rw', 'Gasabo', 'Kimironko Commercial Center');
INSERT INTO customer VALUES ('CUST-002', 'Simba Supermarket', '0788445566', 'supply@simba.rw', 'Nyarugenge', 'KN 4 Ave City Center');
INSERT INTO customer VALUES ('CUST-003', 'Bourbon Coffee Rwanda', '0788778899', 'procurement@bourbon.rw', 'Kicukiro', 'Sonatubes Junction');
INSERT INTO customer VALUES ('CUST-004', 'Sawa Citi Supermarket', '0788223344', 'stock@sawaciti.rw', 'Gasabo', 'Remera Gisimenti');
INSERT INTO customer VALUES ('CUST-005', 'Marriott Kigali Kitchen', '0788556677', 'chef.supply@marriott.rw', 'Nyarugenge', 'KN 3 Ave');
INSERT INTO customer VALUES ('CUST-006', 'Nyamirambo Bakery Hub', '0788990011', 'bakery@nyamihub.rw', 'Nyarugenge', 'Kivugiza Road');
INSERT INTO customer VALUES ('CUST-007', 'Kicukiro Agro Wholesale', '0788334455', 'agro@kicukiro.rw', 'Kicukiro', 'Kagarama Market');
INSERT INTO customer VALUES ('CUST-008', 'Rubavu Lakefront Hotel', '0788667788', 'orders@lakefront.rw', 'Rubavu', 'Gisenyi Lake Shore');
INSERT INTO customer VALUES ('CUST-009', 'Huye Campus Canteen', '0788123456', 'canteen@huyecampus.rw', 'Huye', 'Ngoma Sector');
INSERT INTO customer VALUES ('CUST-010', 'Musanze Fresh Foods', '0788654321', 'fresh@musanze.rw', 'Musanze', 'Muhoza Market');

-- Generate 120 realistic commercial sales orders, order items, and payments
DECLARE
    v_order_id    NUMBER;
    v_cust_id     VARCHAR2(20);
    v_prod_id     VARCHAR2(20);
    v_price       NUMBER(10,2);
    v_qty         NUMBER(10);
    v_total       NUMBER(12,2);
    v_status      VARCHAR2(20);
    v_mode        VARCHAR2(20);
    v_order_dt    DATE;
BEGIN
    FOR i IN 1..120 LOOP
        v_cust_id := 'CUST-' || LPAD(MOD(i - 1, 10) + 1, 3, '0');
        v_order_dt := DATE '2026-09-01' + MOD(i * 2, 90);

        CASE MOD(i, 4)
            WHEN 0 THEN v_prod_id := 'P-EGG-LG'; v_price := 4500;
            WHEN 1 THEN v_prod_id := 'P-EGG-MD'; v_price := 4000;
            WHEN 2 THEN v_prod_id := 'P-EGG-SM'; v_price := 3500;
            ELSE        v_prod_id := 'P-MANURE'; v_price := 3000;
        END CASE;

        v_qty := 5 + MOD(i * 3, 25);
        v_total := v_qty * v_price;
        v_status := CASE WHEN MOD(i, 12) = 0 THEN 'PENDING' ELSE 'COMPLETED' END;

        INSERT INTO sales_order (customer_id, order_date, order_status, total_amount_rwf, created_by)
        VALUES (v_cust_id, v_order_dt, v_status, v_total, 'PRINCE_ADMIN')
        RETURNING order_id INTO v_order_id;

        INSERT INTO order_item (order_id, product_id, quantity, unit_price_rwf, line_total_rwf)
        VALUES (v_order_id, v_prod_id, v_qty, v_price, v_total);

        IF v_status = 'COMPLETED' THEN
            v_mode := CASE MOD(i, 3) WHEN 0 THEN 'MOMO' WHEN 1 THEN 'BANK_TRANSFER' ELSE 'CASH' END;
            INSERT INTO payment (order_id, payment_date, amount_paid_rwf, payment_mode, transaction_ref)
            VALUES (v_order_id, v_order_dt, v_total, v_mode, 'TXN-2026-' || LPAD(i, 5, '0'));
        END IF;
    END LOOP;
    COMMIT;
END;
/

-- Summary row counts across all 12 tables
SELECT 'DIET' AS table_name, COUNT(*) AS row_count FROM diet
UNION ALL SELECT 'HEN', COUNT(*) FROM hen
UNION ALL SELECT 'FEED_INTAKE', COUNT(*) FROM feed_intake
UNION ALL SELECT 'EGG_PRODUCTION', COUNT(*) FROM egg_production
UNION ALL SELECT 'CLUTCH_OBSERVATION', COUNT(*) FROM clutch_observation
UNION ALL SELECT 'PRODUCT_INVENTORY', COUNT(*) FROM product_inventory
UNION ALL SELECT 'CUSTOMER', COUNT(*) FROM customer
UNION ALL SELECT 'SALES_ORDER', COUNT(*) FROM sales_order
UNION ALL SELECT 'ORDER_ITEM', COUNT(*) FROM order_item
UNION ALL SELECT 'PAYMENT', COUNT(*) FROM payment
UNION ALL SELECT 'APP_CONFIG', COUNT(*) FROM app_config;
