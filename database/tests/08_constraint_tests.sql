/*
================================================================================
SCRIPT      : 08_constraint_tests.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Proves all constraint types (PK, FK, NOT NULL, UNIQUE, CHECK,
              DEFAULT) reject invalid data with exact Oracle error messages,
              and displays ENABLED/VALIDATED status for all constraints.
================================================================================
*/

SET DEFINE OFF
SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100

PROMPT ========================================================================
PROMPT 1. TEST PRIMARY KEY VIOLATION (ORA-00001)
PROMPT ========================================================================
BEGIN
    INSERT INTO diet (diet_id, crude_protein_pct, diet_description)
    VALUES (14, 22.0, 'Duplicate PK Test');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('PK Test Rejected -> ' || SQLERRM);
END;
/

PROMPT ========================================================================
PROMPT 2. TEST FOREIGN KEY VIOLATION (ORA-02291)
PROMPT ========================================================================
BEGIN
    INSERT INTO sales_order (customer_id, total_amount_rwf)
    VALUES ('CUST-999', 10000);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('FK Test Rejected -> ' || SQLERRM);
END;
/

PROMPT ========================================================================
PROMPT 3. TEST NOT NULL VIOLATION (ORA-01400)
PROMPT ========================================================================
BEGIN
    INSERT INTO customer (customer_id, customer_name, phone_number, district)
    VALUES ('CUST-BAD', NULL, '0789999999', 'Gasabo');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('NOT NULL Test Rejected -> ' || SQLERRM);
END;
/

PROMPT ========================================================================
PROMPT 4. TEST UNIQUE VIOLATION (ORA-00001 on uq_customer_phone)
PROMPT ========================================================================
BEGIN
    INSERT INTO customer (customer_id, customer_name, phone_number, district)
    VALUES ('CUST-DUP', 'Duplicate Phone Store', '0788112233', 'Gasabo');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('UNIQUE Test Rejected -> ' || SQLERRM);
END;
/

PROMPT ========================================================================
PROMPT 5. TEST CHECK VIOLATION (ORA-02290 on ck_product_inventory_qty)
PROMPT ========================================================================
BEGIN
    UPDATE product_inventory
    SET stock_quantity = -5
    WHERE product_id = 'P-EGG-LG';
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('CHECK Test (Negative Stock) Rejected -> ' || SQLERRM);
END;
/

PROMPT ========================================================================
PROMPT 6. TEST CHECK VIOLATION (ORA-02290 on ck_payment_mode)
PROMPT ========================================================================
BEGIN
    INSERT INTO payment (order_id, amount_paid_rwf, payment_mode, transaction_ref)
    SELECT MIN(order_id), 4500, 'BITCOIN', 'TXN-BAD-MODE' FROM sales_order;
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('CHECK Test (Invalid Payment Mode) Rejected -> ' || SQLERRM);
END;
/

PROMPT ========================================================================
PROMPT 7. VERIFY DEFAULT VALUES WORK AUTOMATICALLY
PROMPT ========================================================================
DECLARE
    v_status VARCHAR2(20);
    v_qty    NUMBER;
BEGIN
    INSERT INTO product_inventory (product_id, product_name, product_type, unit_of_measure, unit_price_rwf)
    VALUES ('P-TEST-DEF', 'Default Test Item', 'MANURE', 'Bag', 1000);

    SELECT stock_quantity INTO v_qty FROM product_inventory WHERE product_id = 'P-TEST-DEF';
    DBMS_OUTPUT.PUT_LINE('DEFAULT stock_quantity applied automatically: ' || v_qty);
    ROLLBACK;
END;
/

PROMPT ========================================================================
PROMPT 8. DATA DICTIONARY STATUS OF ALL CONSTRAINTS
PROMPT ========================================================================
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
