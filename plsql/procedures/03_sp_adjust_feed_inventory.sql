/*
================================================================================
SCRIPT      : 03_sp_adjust_feed_inventory.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Adjusts stock levels (positive restock or negative consumption)
              for farm SKUs using IN OUT delta and OUT resulting balance.
================================================================================
*/

SET DEFINE OFF

CREATE OR REPLACE PROCEDURE sp_adjust_feed_inventory (
    p_product_id IN     product_inventory.product_id%TYPE,
    p_qty_delta  IN OUT product_inventory.stock_quantity%TYPE,
    p_reason     IN     audit_log.reason_msg%TYPE,
    p_new_stock  OUT    product_inventory.stock_quantity%TYPE
)
IS
    v_curr_stock    product_inventory.stock_quantity%TYPE;
    e_zero_delta    EXCEPTION;
    e_neg_result    EXCEPTION;
BEGIN
    IF p_qty_delta IS NULL OR p_qty_delta = 0 THEN
        RAISE e_zero_delta;
    END IF;

    SELECT stock_quantity INTO v_curr_stock
    FROM product_inventory
    WHERE product_id = p_product_id
    FOR UPDATE;

    IF (v_curr_stock + p_qty_delta) < 0 THEN
        RAISE e_neg_result;
    END IF;

    SAVEPOINT sp_adj_start;

    UPDATE product_inventory
    SET stock_quantity = stock_quantity + p_qty_delta
    WHERE product_id = p_product_id
    RETURNING stock_quantity INTO p_new_stock;

    INSERT INTO audit_log (table_name, operation_type, record_id, changed_by, action_result, old_value, new_value, reason_msg)
    VALUES ('PRODUCT_INVENTORY', 'UPDATE', p_product_id, USER, 'ALLOWED',
            'stock=' || v_curr_stock, 'stock=' || p_new_stock,
            NVL(p_reason, 'Manual inventory adjustment'));

EXCEPTION
    WHEN e_zero_delta THEN
        RAISE_APPLICATION_ERROR(-20031, 'Adjustment delta cannot be zero or NULL.');
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20032, 'Product SKU "' || p_product_id || '" not found.');
    WHEN e_neg_result THEN
        RAISE_APPLICATION_ERROR(-20033, 'Adjustment denied: resulting stock would be negative (' || (v_curr_stock + p_qty_delta) || ').');
    WHEN OTHERS THEN
        ROLLBACK TO sp_adj_start;
        RAISE_APPLICATION_ERROR(-20099, 'Inventory adjustment error: ' || SQLERRM);
END sp_adjust_feed_inventory;
/
SHOW ERRORS PROCEDURE sp_adjust_feed_inventory
