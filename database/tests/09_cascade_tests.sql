/*
================================================================================
SCRIPT      : 09_cascade_tests.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Demonstrates all three Oracle referential delete actions:
              ON DELETE CASCADE, ON DELETE SET NULL, and NO ACTION.
================================================================================
*/

SET DEFINE OFF
SET SERVEROUTPUT ON

PROMPT ========================================================================
PROMPT TEST 1: ON DELETE CASCADE (fk_order_item_order: ORDER_ITEM -> SALES_ORDER)
PROMPT ========================================================================
DECLARE
    v_ord_id   NUMBER;
    v_before   NUMBER;
    v_after    NUMBER;
BEGIN
    INSERT INTO sales_order (customer_id, order_status, total_amount_rwf)
    VALUES ('CUST-001', 'PENDING', 9000)
    RETURNING order_id INTO v_ord_id;

    INSERT INTO order_item (order_id, product_id, quantity, unit_price_rwf, line_total_rwf)
    VALUES (v_ord_id, 'P-EGG-LG', 2, 4500, 9000);

    SELECT COUNT(*) INTO v_before FROM order_item WHERE order_id = v_ord_id;
    DBMS_OUTPUT.PUT_LINE('Child ORDER_ITEM rows BEFORE deleting parent SALES_ORDER ' || v_ord_id || ': ' || v_before);

    DELETE FROM sales_order WHERE order_id = v_ord_id;

    SELECT COUNT(*) INTO v_after FROM order_item WHERE order_id = v_ord_id;
    DBMS_OUTPUT.PUT_LINE('Child ORDER_ITEM rows AFTER deleting parent SALES_ORDER ' || v_ord_id || ': ' || v_after || ' (CASCADED)');
    ROLLBACK;
END;
/

PROMPT ========================================================================
PROMPT TEST 2: ON DELETE SET NULL (fk_hen_diet: HEN -> DIET)
PROMPT ========================================================================
DECLARE
    v_diet_after NUMBER;
    v_hen_exists NUMBER;
BEGIN
    INSERT INTO diet (diet_id, crude_protein_pct, diet_description)
    VALUES (99, 19.5, 'Temporary Experimental Diet 99');

    INSERT INTO hen (hen_id, diet_id, raw_hen_no, initial_bw_g)
    VALUES (9901, 99, 1, 1450);

    DBMS_OUTPUT.PUT_LINE('Inserted DIET 99 and child HEN 9901 (diet_id = 99).');

    DELETE FROM diet WHERE diet_id = 99;

    SELECT COUNT(*), MAX(diet_id) INTO v_hen_exists, v_diet_after
    FROM hen WHERE hen_id = 9901;

    DBMS_OUTPUT.PUT_LINE('After deleting DIET 99 -> HEN 9901 still exists: ' || v_hen_exists ||
                         ', HEN.diet_id is now: ' || NVL(TO_CHAR(v_diet_after), 'NULL (SET NULL CONFIRMED)'));
    ROLLBACK;
END;
/

PROMPT ========================================================================
PROMPT TEST 3: NO ACTION (fk_sales_order_customer: SALES_ORDER -> CUSTOMER)
PROMPT ========================================================================
BEGIN
    DELETE FROM customer WHERE customer_id = 'CUST-001';
    DBMS_OUTPUT.PUT_LINE('ERROR: Customer delete should not have succeeded!');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Parent CUSTOMER delete REJECTED as expected -> ' || SQLERRM);
        ROLLBACK;
END;
/
