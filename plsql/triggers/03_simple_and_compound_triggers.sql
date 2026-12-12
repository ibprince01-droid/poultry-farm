/*
================================================================================
SCRIPT      : 03_simple_and_compound_triggers.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Implements two simple triggers (PRODUCT_INVENTORY, EGG_PRODUCTION)
              and one compound trigger (SALES_ORDER) enforcing the mandatory
              weekday/holiday rule and logging every ALLOWED/DENIED attempt.
================================================================================
*/

SET DEFINE OFF

-- ============================================================================
-- 1. SIMPLE TRIGGER: trg_protect_product_inventory
-- Enforces weekday/holiday restriction and logs every row attempt autonomously.
-- ============================================================================
CREATE OR REPLACE TRIGGER trg_protect_product_inventory
BEFORE INSERT OR UPDATE OR DELETE ON product_inventory
FOR EACH ROW
DECLARE
    v_op       VARCHAR2(10);
    v_rec_id   VARCHAR2(100);
    v_rule_res VARCHAR2(300);
    v_status   VARCHAR2(15);
    v_msg      VARCHAR2(300);
BEGIN
    v_op := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    v_rec_id := NVL(:NEW.product_id, :OLD.product_id);
    v_rule_res := fn_check_dml_rule(SYSDATE);
    v_status := SUBSTR(v_rule_res, 1, INSTR(v_rule_res, '|') - 1);
    v_msg    := SUBSTR(v_rule_res, INSTR(v_rule_res, '|') + 1);

    sp_log_audit_autonomous(
        'PRODUCT_INVENTORY', v_op, v_rec_id, v_status,
        CASE WHEN INSERTING THEN NULL ELSE 'stock=' || :OLD.stock_quantity END,
        CASE WHEN DELETING THEN NULL ELSE 'stock=' || :NEW.stock_quantity END,
        v_msg
    );

    IF v_status = 'DENIED' THEN
        RAISE_APPLICATION_ERROR(-20101, 'ACTION BLOCKED on PRODUCT_INVENTORY: ' || v_msg);
    END IF;
END trg_protect_product_inventory;
/
SHOW ERRORS TRIGGER trg_protect_product_inventory

-- ============================================================================
-- 2. SIMPLE TRIGGER: trg_protect_egg_production
-- Protects weekly laying records from unauthorized weekday/holiday changes.
-- ============================================================================
CREATE OR REPLACE TRIGGER trg_protect_egg_production
BEFORE INSERT OR UPDATE OR DELETE ON egg_production
FOR EACH ROW
DECLARE
    v_op       VARCHAR2(10);
    v_rec_id   VARCHAR2(100);
    v_rule_res VARCHAR2(300);
    v_status   VARCHAR2(15);
    v_msg      VARCHAR2(300);
BEGIN
    v_op := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    v_rec_id := 'hen=' || NVL(:NEW.hen_id, :OLD.hen_id) || ',wk=' || NVL(:NEW.week_no, :OLD.week_no);
    v_rule_res := fn_check_dml_rule(SYSDATE);
    v_status := SUBSTR(v_rule_res, 1, INSTR(v_rule_res, '|') - 1);
    v_msg    := SUBSTR(v_rule_res, INSTR(v_rule_res, '|') + 1);

    sp_log_audit_autonomous(
        'EGG_PRODUCTION', v_op, v_rec_id, v_status,
        CASE WHEN INSERTING THEN NULL ELSE 'eggs=' || :OLD.eggs_laid END,
        CASE WHEN DELETING THEN NULL ELSE 'eggs=' || :NEW.eggs_laid END,
        v_msg
    );

    IF v_status = 'DENIED' THEN
        RAISE_APPLICATION_ERROR(-20102, 'ACTION BLOCKED on EGG_PRODUCTION: ' || v_msg);
    END IF;
END trg_protect_egg_production;
/
SHOW ERRORS TRIGGER trg_protect_egg_production

-- ============================================================================
-- 3. COMPOUND TRIGGER: trg_compound_sales_order
-- Why Compound Trigger?
-- 1) BEFORE STATEMENT checks the weekday/holiday restriction once per DML statement.
-- 2) AFTER EACH ROW buffers affected order IDs into a PL/SQL collection without
--    causing ORA-04091 (mutating table error).
-- 3) AFTER STATEMENT writes consolidated audit records cleanly after row changes.
-- ============================================================================
CREATE OR REPLACE TRIGGER trg_compound_sales_order
FOR INSERT OR UPDATE OR DELETE ON sales_order
COMPOUND TRIGGER

    TYPE t_audit_rec IS RECORD (
        op_type  VARCHAR2(10),
        rec_id   VARCHAR2(100),
        old_val  VARCHAR2(300),
        new_val  VARCHAR2(300)
    );
    TYPE t_audit_list IS TABLE OF t_audit_rec INDEX BY PLS_INTEGER;
    g_changes t_audit_list;
    g_rule_msg VARCHAR2(300);

    BEFORE STATEMENT IS
        v_rule_res VARCHAR2(300);
        v_status   VARCHAR2(15);
        v_op       VARCHAR2(10);
    BEGIN
        g_changes.DELETE;
        v_op := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
        v_rule_res := fn_check_dml_rule(SYSDATE);
        v_status   := SUBSTR(v_rule_res, 1, INSTR(v_rule_res, '|') - 1);
        g_rule_msg := SUBSTR(v_rule_res, INSTR(v_rule_res, '|') + 1);

        IF v_status = 'DENIED' THEN
            sp_log_audit_autonomous('SALES_ORDER', v_op, 'STATEMENT', 'DENIED', NULL, NULL, g_rule_msg);
            RAISE_APPLICATION_ERROR(-20103, 'ACTION BLOCKED on SALES_ORDER: ' || g_rule_msg);
        END IF;
    END BEFORE STATEMENT;

    AFTER EACH ROW IS
        v_idx PLS_INTEGER := g_changes.COUNT + 1;
    BEGIN
        g_changes(v_idx).op_type := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
        g_changes(v_idx).rec_id  := TO_CHAR(NVL(:NEW.order_id, :OLD.order_id));
        g_changes(v_idx).old_val := CASE WHEN INSERTING THEN NULL ELSE 'status=' || :OLD.order_status || ',total=' || :OLD.total_amount_rwf END;
        g_changes(v_idx).new_val := CASE WHEN DELETING THEN NULL ELSE 'status=' || :NEW.order_status || ',total=' || :NEW.total_amount_rwf END;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
    BEGIN
        FOR i IN 1 .. g_changes.COUNT LOOP
            sp_log_audit_autonomous(
                'SALES_ORDER',
                g_changes(i).op_type,
                g_changes(i).rec_id,
                'ALLOWED',
                g_changes(i).old_val,
                g_changes(i).new_val,
                g_rule_msg
            );
        END LOOP;
        g_changes.DELETE;
    END AFTER STATEMENT;

END trg_compound_sales_order;
/
SHOW ERRORS TRIGGER trg_compound_sales_order
