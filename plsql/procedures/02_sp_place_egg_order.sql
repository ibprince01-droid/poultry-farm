/*
================================================================================
SCRIPT      : 02_sp_place_egg_order.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Atomic sales order processor using SELECT FOR UPDATE, SAVEPOINT,
              explicit validation, stock deduction, and payment settlement.
              Rolls back cleanly on partial failure leaving data unchanged.
================================================================================
*/

SET DEFINE OFF

CREATE OR REPLACE PROCEDURE sp_place_egg_order (
    p_customer_id   IN  sales_order.customer_id%TYPE,
    p_product_id    IN  order_item.product_id%TYPE,
    p_quantity      IN  order_item.quantity%TYPE,
    p_payment_mode  IN  payment.payment_mode%TYPE,
    p_tx_ref        IN  payment.transaction_ref%TYPE,
    p_order_id      OUT sales_order.order_id%TYPE,
    p_total_rwf     OUT sales_order.total_amount_rwf%TYPE
)
IS
    v_stock             product_inventory.stock_quantity%TYPE;
    v_unit_price        product_inventory.unit_price_rwf%TYPE;
    v_cust_exists       NUMBER;
    v_max_order_qty     NUMBER;
    e_insufficient_stk  EXCEPTION;
    e_invalid_qty       EXCEPTION;
    e_cust_not_found    EXCEPTION;
    e_invalid_pay_mode  EXCEPTION;
BEGIN
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        RAISE e_invalid_qty;
    END IF;

    v_max_order_qty := TO_NUMBER(fn_get_config_value('MAX_ORDER_QTY_SINGLE'));
    IF p_quantity > v_max_order_qty THEN
        RAISE_APPLICATION_ERROR(-20004, 'Quantity ' || p_quantity || ' exceeds max single-line limit (' || v_max_order_qty || ').');
    END IF;

    IF p_payment_mode NOT IN ('MOMO', 'BANK_TRANSFER', 'CASH') THEN
        RAISE e_invalid_pay_mode;
    END IF;

    SELECT COUNT(*) INTO v_cust_exists FROM customer WHERE customer_id = p_customer_id;
    IF v_cust_exists = 0 THEN
        RAISE e_cust_not_found;
    END IF;

    -- Establish transaction SAVEPOINT for all-or-nothing rollback
    SAVEPOINT sp_order_start;

    -- Lock inventory row to prevent concurrent overselling
    SELECT stock_quantity, unit_price_rwf
    INTO v_stock, v_unit_price
    FROM product_inventory
    WHERE product_id = p_product_id
    FOR UPDATE;

    IF v_stock < p_quantity THEN
        RAISE e_insufficient_stk;
    END IF;

    p_total_rwf := p_quantity * v_unit_price;

    -- Step 1: Create Sales Order Header
    INSERT INTO sales_order (customer_id, order_date, order_status, total_amount_rwf, created_by)
    VALUES (p_customer_id, SYSDATE, 'COMPLETED', p_total_rwf, USER)
    RETURNING order_id INTO p_order_id;

    -- Step 2: Insert Line Item
    INSERT INTO order_item (order_id, product_id, quantity, unit_price_rwf, line_total_rwf)
    VALUES (p_order_id, p_product_id, p_quantity, v_unit_price, p_total_rwf);

    -- Step 3: Deduct Inventory Stock
    UPDATE product_inventory
    SET stock_quantity = stock_quantity - p_quantity
    WHERE product_id = p_product_id;

    -- Step 4: Record Payment (could fail on duplicate transaction_ref!)
    INSERT INTO payment (order_id, payment_date, amount_paid_rwf, payment_mode, transaction_ref)
    VALUES (p_order_id, SYSDATE, p_total_rwf, p_payment_mode, p_tx_ref);

EXCEPTION
    WHEN e_invalid_qty THEN
        RAISE_APPLICATION_ERROR(-20002, 'Order quantity must be greater than zero.');
    WHEN e_invalid_pay_mode THEN
        RAISE_APPLICATION_ERROR(-20003, 'Invalid payment mode "' || p_payment_mode || '". Allowed: MOMO, BANK_TRANSFER, CASH.');
    WHEN e_cust_not_found THEN
        RAISE_APPLICATION_ERROR(-20005, 'Customer "' || p_customer_id || '" does not exist.');
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO sp_order_start;
        RAISE_APPLICATION_ERROR(-20006, 'Product SKU "' || p_product_id || '" not found in inventory.');
    WHEN e_insufficient_stk THEN
        ROLLBACK TO sp_order_start;
        RAISE_APPLICATION_ERROR(-20001, 'Insufficient stock for ' || p_product_id || ': requested ' || p_quantity || ', available ' || v_stock || '.');
    WHEN DUP_VAL_ON_INDEX THEN
        ROLLBACK TO sp_order_start;
        RAISE_APPLICATION_ERROR(-20007, 'Duplicate transaction reference "' || p_tx_ref || '". Entire order rolled back.');
    WHEN OTHERS THEN
        ROLLBACK TO sp_order_start;
        RAISE_APPLICATION_ERROR(-20099, 'Order failed and rolled back cleanly: ' || SQLERRM);
END sp_place_egg_order;
/
SHOW ERRORS PROCEDURE sp_place_egg_order
