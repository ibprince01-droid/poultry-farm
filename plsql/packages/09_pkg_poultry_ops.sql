/*
================================================================================
SCRIPT      : 09_pkg_poultry_ops.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Unified PL/SQL Package grouping sales processing, flock KPI
              analytics, bulk restock alerts, and private helper subprograms.
================================================================================
*/

SET DEFINE OFF

CREATE OR REPLACE PACKAGE pkg_poultry_ops AS
    -- Public custom exceptions
    e_insufficient_stock EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_insufficient_stock, -20001);

    e_invalid_quantity   EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_invalid_quantity, -20002);

    -- Public subprograms
    PROCEDURE sp_process_sale (
        p_customer_id  IN  sales_order.customer_id%TYPE,
        p_product_id   IN  order_item.product_id%TYPE,
        p_quantity     IN  order_item.quantity%TYPE,
        p_payment_mode IN  payment.payment_mode%TYPE,
        p_tx_ref       IN  payment.transaction_ref%TYPE,
        p_order_id     OUT sales_order.order_id%TYPE,
        p_total_rwf    OUT sales_order.total_amount_rwf%TYPE
    );

    PROCEDURE sp_scan_low_stock (
        p_alerts_count OUT NUMBER
    );

    FUNCTION fn_calc_fcr (
        p_diet_id IN diet.diet_id%TYPE
    ) RETURN NUMBER;

    FUNCTION fn_get_customer_total_spent (
        p_customer_id IN customer.customer_id%TYPE
    ) RETURN NUMBER;
END pkg_poultry_ops;
/
SHOW ERRORS PACKAGE pkg_poultry_ops

CREATE OR REPLACE PACKAGE BODY pkg_poultry_ops AS

    -- ========================================================================
    -- PRIVATE HELPER FUNCTION (Hidden from external callers)
    -- ========================================================================
    FUNCTION fn_priv_compute_line_total (
        p_qty        IN order_item.quantity%TYPE,
        p_unit_price IN order_item.unit_price_rwf%TYPE
    ) RETURN order_item.line_total_rwf%TYPE
    IS
    BEGIN
        RETURN ROUND(p_qty * p_unit_price, 2);
    END fn_priv_compute_line_total;

    -- ========================================================================
    -- PRIVATE HELPER PROCEDURE (Hidden from external callers)
    -- ========================================================================
    PROCEDURE sp_priv_write_audit (
        p_table  IN audit_log.table_name%TYPE,
        p_op     IN audit_log.operation_type%TYPE,
        p_rec_id IN audit_log.record_id%TYPE,
        p_msg    IN audit_log.reason_msg%TYPE
    )
    IS
    BEGIN
        INSERT INTO audit_log (table_name, operation_type, record_id, changed_by, action_result, reason_msg)
        VALUES (p_table, p_op, p_rec_id, USER, 'ALLOWED', p_msg);
    END sp_priv_write_audit;

    -- ========================================================================
    -- PUBLIC: Process Commercial Sale
    -- ========================================================================
    PROCEDURE sp_process_sale (
        p_customer_id  IN  sales_order.customer_id%TYPE,
        p_product_id   IN  order_item.product_id%TYPE,
        p_quantity     IN  order_item.quantity%TYPE,
        p_payment_mode IN  payment.payment_mode%TYPE,
        p_tx_ref       IN  payment.transaction_ref%TYPE,
        p_order_id     OUT sales_order.order_id%TYPE,
        p_total_rwf    OUT sales_order.total_amount_rwf%TYPE
    )
    IS
        v_stock      product_inventory.stock_quantity%TYPE;
        v_unit_price product_inventory.unit_price_rwf%TYPE;
    BEGIN
        IF p_quantity IS NULL OR p_quantity <= 0 THEN
            RAISE_APPLICATION_ERROR(-20002, 'Quantity must be positive.');
        END IF;

        SAVEPOINT sp_pkg_sale;

        SELECT stock_quantity, unit_price_rwf
        INTO v_stock, v_unit_price
        FROM product_inventory
        WHERE product_id = p_product_id
        FOR UPDATE;

        IF v_stock < p_quantity THEN
            RAISE_APPLICATION_ERROR(-20001, 'Insufficient stock: requested ' || p_quantity || ', available ' || v_stock);
        END IF;

        -- Call private helper function to compute line total
        p_total_rwf := fn_priv_compute_line_total(p_quantity, v_unit_price);

        INSERT INTO sales_order (customer_id, order_date, order_status, total_amount_rwf, created_by)
        VALUES (p_customer_id, SYSDATE, 'COMPLETED', p_total_rwf, USER)
        RETURNING order_id INTO p_order_id;

        INSERT INTO order_item (order_id, product_id, quantity, unit_price_rwf, line_total_rwf)
        VALUES (p_order_id, p_product_id, p_quantity, v_unit_price, p_total_rwf);

        UPDATE product_inventory
        SET stock_quantity = stock_quantity - p_quantity
        WHERE product_id = p_product_id;

        INSERT INTO payment (order_id, payment_date, amount_paid_rwf, payment_mode, transaction_ref)
        VALUES (p_order_id, SYSDATE, p_total_rwf, p_payment_mode, p_tx_ref);

        -- Call private audit helper
        sp_priv_write_audit('SALES_ORDER', 'INSERT', TO_CHAR(p_order_id),
                            'Package sale completed for ' || p_customer_id || ' (' || p_total_rwf || ' RWF)');

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            ROLLBACK TO sp_pkg_sale;
            RAISE_APPLICATION_ERROR(-20006, 'Product "' || p_product_id || '" not found.');
        WHEN OTHERS THEN
            ROLLBACK TO sp_pkg_sale;
            RAISE;
    END sp_process_sale;

    -- ========================================================================
    -- PUBLIC: Scan Low Stock via Explicit Cursor + BULK COLLECT + FORALL
    -- ========================================================================
    PROCEDURE sp_scan_low_stock (
        p_alerts_count OUT NUMBER
    )
    IS
    BEGIN
        sp_bulk_restock_alerts(p_alerts_count);
    END sp_scan_low_stock;

    -- ========================================================================
    -- PUBLIC: Calculate Diet FCR
    -- ========================================================================
    FUNCTION fn_calc_fcr (
        p_diet_id IN diet.diet_id%TYPE
    ) RETURN NUMBER
    IS
    BEGIN
        RETURN fn_calc_diet_fcr(p_diet_id);
    END fn_calc_fcr;

    -- ========================================================================
    -- PUBLIC: Customer Total Lifetime Revenue Lookup
    -- ========================================================================
    FUNCTION fn_get_customer_total_spent (
        p_customer_id IN customer.customer_id%TYPE
    ) RETURN NUMBER
    IS
        v_cust_cnt NUMBER;
        v_sum_rwf  NUMBER := 0;
    BEGIN
        SELECT COUNT(*) INTO v_cust_cnt FROM customer WHERE customer_id = p_customer_id;
        IF v_cust_cnt = 0 THEN
            RAISE_APPLICATION_ERROR(-20005, 'Customer "' || p_customer_id || '" not found.');
        END IF;

        SELECT NVL(SUM(total_amount_rwf), 0)
        INTO v_sum_rwf
        FROM sales_order
        WHERE customer_id = p_customer_id AND order_status = 'COMPLETED';

        RETURN v_sum_rwf;
    END fn_get_customer_total_spent;

END pkg_poultry_ops;
/
SHOW ERRORS PACKAGE BODY pkg_poultry_ops
