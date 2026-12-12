/*
================================================================================
SCRIPT      : 04_sp_bulk_restock_alerts.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Uses an explicit cursor with BULK COLLECT and FORALL to scan
              PRODUCT_INVENTORY for low-stock items and bulk-log reorder
              warnings into AUDIT_LOG in a single context switch.
================================================================================
*/

SET DEFINE OFF

CREATE OR REPLACE PROCEDURE sp_bulk_restock_alerts (
    p_alerts_logged OUT NUMBER
)
IS
    CURSOR cur_low_stock IS
        SELECT product_id, product_name, stock_quantity, reorder_level
        FROM product_inventory
        WHERE stock_quantity <= reorder_level
        ORDER BY stock_quantity ASC;

    TYPE t_low_stock_tab IS TABLE OF cur_low_stock%ROWTYPE;
    v_items t_low_stock_tab;
BEGIN
    p_alerts_logged := 0;

    OPEN cur_low_stock;
    FETCH cur_low_stock BULK COLLECT INTO v_items;
    CLOSE cur_low_stock;

    IF v_items.COUNT = 0 THEN
        RETURN;
    END IF;

    -- Bulk insert alert notices using FORALL to minimize SQL/PLSQL context switches
    FORALL i IN 1 .. v_items.COUNT
        INSERT INTO audit_log (
            table_name, operation_type, record_id, changed_by,
            action_result, old_value, new_value, reason_msg
        )
        VALUES (
            'PRODUCT_INVENTORY',
            'RESTOCK_ALERT',
            v_items(i).product_id,
            USER,
            'ALLOWED',
            'stock=' || v_items(i).stock_quantity,
            'reorder_level=' || v_items(i).reorder_level,
            'Automated low-stock alert for ' || v_items(i).product_name
        );

    p_alerts_logged := SQL%ROWCOUNT;
EXCEPTION
    WHEN OTHERS THEN
        IF cur_low_stock%ISOPEN THEN
            CLOSE cur_low_stock;
        END IF;
        RAISE_APPLICATION_ERROR(-20099, 'Bulk restock alert error: ' || SQLERRM);
END sp_bulk_restock_alerts;
/
SHOW ERRORS PROCEDURE sp_bulk_restock_alerts
