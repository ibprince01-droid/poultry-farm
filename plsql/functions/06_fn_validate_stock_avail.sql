/*
================================================================================
SCRIPT      : 06_fn_validate_stock_avail.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Validation function verifying whether sufficient stock exists
              for a given SKU and requested quantity.
================================================================================
*/

SET DEFINE OFF

CREATE OR REPLACE FUNCTION fn_validate_stock_avail (
    p_product_id IN product_inventory.product_id%TYPE,
    p_req_qty    IN product_inventory.stock_quantity%TYPE
) RETURN VARCHAR2
IS
    v_stock product_inventory.stock_quantity%TYPE;
BEGIN
    IF p_req_qty IS NULL OR p_req_qty <= 0 THEN
        RETURN 'INVALID_QTY';
    END IF;

    SELECT stock_quantity
    INTO v_stock
    FROM product_inventory
    WHERE product_id = p_product_id;

    IF v_stock >= p_req_qty THEN
        RETURN 'AVAILABLE';
    ELSE
        RETURN 'INSUFFICIENT';
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 'PRODUCT_NOT_FOUND';
    WHEN OTHERS THEN
        RETURN 'ERROR';
END fn_validate_stock_avail;
/
SHOW ERRORS FUNCTION fn_validate_stock_avail
