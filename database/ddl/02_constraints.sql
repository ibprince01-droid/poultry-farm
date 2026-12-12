/*
================================================================================
SCRIPT      : 02_constraints.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Applies named FOREIGN KEY, UNIQUE, and CHECK constraints across
              all tables and verifies every constraint is ENABLED and VALIDATED.
================================================================================
*/

SET DEFINE OFF
-- Run as PRINCE_ADMIN connected to d_20252ima067_prince_pltry_db

-- UNIQUE CONSTRAINTS
ALTER TABLE diet ADD CONSTRAINT uq_diet_cp UNIQUE (crude_protein_pct);
ALTER TABLE hen ADD CONSTRAINT uq_hen_diet_raw UNIQUE (diet_id, raw_hen_no);
ALTER TABLE feed_intake ADD CONSTRAINT uq_feed_intake_diet_wk UNIQUE (diet_id, week_no);
ALTER TABLE egg_production ADD CONSTRAINT uq_egg_production_hen_wk UNIQUE (hen_id, week_no);
ALTER TABLE product_inventory ADD CONSTRAINT uq_product_inventory_name UNIQUE (product_name);
ALTER TABLE customer ADD CONSTRAINT uq_customer_phone UNIQUE (phone_number);
ALTER TABLE customer ADD CONSTRAINT uq_customer_email UNIQUE (email);
ALTER TABLE order_item ADD CONSTRAINT uq_order_item_ord_prod UNIQUE (order_id, product_id);
ALTER TABLE payment ADD CONSTRAINT uq_payment_tx_ref UNIQUE (transaction_ref);

-- CHECK CONSTRAINTS
ALTER TABLE diet ADD CONSTRAINT ck_diet_cp CHECK (crude_protein_pct > 0 AND crude_protein_pct <= 50);
ALTER TABLE diet ADD CONSTRAINT ck_diet_cost CHECK (cost_per_kg_rwf > 0);

ALTER TABLE hen ADD CONSTRAINT ck_hen_init_bw CHECK (initial_bw_g > 500 AND initial_bw_g < 5000);
ALTER TABLE hen ADD CONSTRAINT ck_hen_status CHECK (status IN ('ACTIVE', 'CULLED', 'SICK', 'SOLD'));

ALTER TABLE feed_intake ADD CONSTRAINT ck_feed_intake_wk CHECK (week_no BETWEEN 1 AND 100);
ALTER TABLE feed_intake ADD CONSTRAINT ck_feed_intake_g CHECK (daily_intake_g > 0 AND daily_intake_g <= 300);

ALTER TABLE egg_production ADD CONSTRAINT ck_egg_production_wk CHECK (week_no BETWEEN 1 AND 100);
ALTER TABLE egg_production ADD CONSTRAINT ck_egg_production_eggs CHECK (eggs_laid BETWEEN 0 AND 14);
ALTER TABLE egg_production ADD CONSTRAINT ck_egg_production_bw CHECK (body_weight_g IS NULL OR body_weight_g > 500);

ALTER TABLE clutch_observation ADD CONSTRAINT ck_clutch_observation_wk CHECK (week_no BETWEEN 0 AND 100);
ALTER TABLE clutch_observation ADD CONSTRAINT ck_clutch_observation_day CHECK (day_offset BETWEEN 0 AND 9);
ALTER TABLE clutch_observation ADD CONSTRAINT ck_clutch_observation_wt CHECK (egg_weight_g IS NULL OR (egg_weight_g > 0 AND egg_weight_g <= 200));
ALTER TABLE clutch_observation ADD CONSTRAINT ck_clutch_observation_dmg CHECK (is_damaged_flag IN ('Y', 'N'));

ALTER TABLE product_inventory ADD CONSTRAINT ck_product_inventory_type CHECK (product_type IN ('TABLE_EGG', 'CULLED_BIRD', 'FEED', 'MANURE'));
ALTER TABLE product_inventory ADD CONSTRAINT ck_product_inventory_price CHECK (unit_price_rwf > 0);
ALTER TABLE product_inventory ADD CONSTRAINT ck_product_inventory_qty CHECK (stock_quantity >= 0);
ALTER TABLE product_inventory ADD CONSTRAINT ck_product_inventory_reorder CHECK (reorder_level >= 0);

ALTER TABLE sales_order ADD CONSTRAINT ck_sales_order_status CHECK (order_status IN ('PENDING', 'COMPLETED', 'CANCELLED'));
ALTER TABLE sales_order ADD CONSTRAINT ck_sales_order_total CHECK (total_amount_rwf >= 0);

ALTER TABLE order_item ADD CONSTRAINT ck_order_item_qty CHECK (quantity > 0);
ALTER TABLE order_item ADD CONSTRAINT ck_order_item_price CHECK (unit_price_rwf > 0);
ALTER TABLE order_item ADD CONSTRAINT ck_order_item_total CHECK (line_total_rwf > 0);

ALTER TABLE payment ADD CONSTRAINT ck_payment_amt CHECK (amount_paid_rwf > 0);
ALTER TABLE payment ADD CONSTRAINT ck_payment_mode CHECK (payment_mode IN ('MOMO', 'BANK_TRANSFER', 'CASH'));

ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_res CHECK (action_result IN ('ALLOWED', 'DENIED'));

-- FOREIGN KEY CONSTRAINTS (Demonstrating ON DELETE SET NULL, ON DELETE CASCADE, and NO ACTION)
ALTER TABLE hen
  ADD CONSTRAINT fk_hen_diet FOREIGN KEY (diet_id)
  REFERENCES diet(diet_id) ON DELETE SET NULL;

ALTER TABLE feed_intake
  ADD CONSTRAINT fk_feed_intake_diet FOREIGN KEY (diet_id)
  REFERENCES diet(diet_id);

ALTER TABLE egg_production
  ADD CONSTRAINT fk_egg_production_hen FOREIGN KEY (hen_id)
  REFERENCES hen(hen_id) ON DELETE CASCADE;

ALTER TABLE clutch_observation
  ADD CONSTRAINT fk_clutch_observation_hen FOREIGN KEY (hen_id)
  REFERENCES hen(hen_id) ON DELETE CASCADE;

ALTER TABLE sales_order
  ADD CONSTRAINT fk_sales_order_customer FOREIGN KEY (customer_id)
  REFERENCES customer(customer_id);

ALTER TABLE order_item
  ADD CONSTRAINT fk_order_item_order FOREIGN KEY (order_id)
  REFERENCES sales_order(order_id) ON DELETE CASCADE;

ALTER TABLE order_item
  ADD CONSTRAINT fk_order_item_product FOREIGN KEY (product_id)
  REFERENCES product_inventory(product_id);

ALTER TABLE payment
  ADD CONSTRAINT fk_payment_order FOREIGN KEY (order_id)
  REFERENCES sales_order(order_id);

-- Verify all user-defined constraints are ENABLED and VALIDATED (no SYS_C* names)
COLUMN constraint_name FORMAT A32
COLUMN constraint_type FORMAT A6
COLUMN table_name FORMAT A22
COLUMN status FORMAT A10
COLUMN validated FORMAT A12
SELECT constraint_name, constraint_type, table_name, status, validated
FROM all_constraints
WHERE owner = SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')
  AND table_name IN (
    'DIET','HEN','FEED_INTAKE','EGG_PRODUCTION','CLUTCH_OBSERVATION',
    'PRODUCT_INVENTORY','CUSTOMER','SALES_ORDER','ORDER_ITEM','PAYMENT',
    'APP_CONFIG','AUDIT_LOG'
  )
ORDER BY table_name, constraint_type, constraint_name;
