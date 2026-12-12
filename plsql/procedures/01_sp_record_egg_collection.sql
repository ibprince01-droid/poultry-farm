/*
================================================================================
SCRIPT      : 01_sp_record_egg_collection.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Records weekly egg production for a hen and converts collected
              eggs into commercial trays in PRODUCT_INVENTORY using APP_CONFIG
              and IN, OUT, and IN OUT parameters.
================================================================================
*/

SET DEFINE OFF

CREATE OR REPLACE PROCEDURE sp_record_egg_collection (
    p_hen_id        IN     egg_production.hen_id%TYPE,
    p_week_no       IN     egg_production.week_no%TYPE,
    p_eggs_laid     IN     egg_production.eggs_laid%TYPE,
    p_body_wt_g     IN     egg_production.body_weight_g%TYPE DEFAULT NULL,
    p_trays_added   OUT    NUMBER,
    p_running_stock IN OUT product_inventory.stock_quantity%TYPE
)
IS
    v_tray_size       NUMBER;
    v_hen_status      hen.status%TYPE;
    e_inactive_hen    EXCEPTION;
    e_invalid_eggs    EXCEPTION;
BEGIN
    IF p_eggs_laid IS NULL OR p_eggs_laid < 0 OR p_eggs_laid > 14 THEN
        RAISE e_invalid_eggs;
    END IF;

    -- Verify hen exists and is ACTIVE
    SELECT status INTO v_hen_status FROM hen WHERE hen_id = p_hen_id;
    IF v_hen_status <> 'ACTIVE' THEN
        RAISE e_inactive_hen;
    END IF;

    -- Fetch dynamic tray size from APP_CONFIG (no magic numbers)
    v_tray_size := TO_NUMBER(fn_get_config_value('STANDARD_TRAY_EGGS'));

    SAVEPOINT sp_before_egg_rec;

    -- Upsert weekly egg production record
    MERGE INTO egg_production tgt
    USING (SELECT p_hen_id AS hen_id, p_week_no AS week_no FROM dual) src
    ON (tgt.hen_id = src.hen_id AND tgt.week_no = src.week_no)
    WHEN MATCHED THEN
        UPDATE SET tgt.eggs_laid = p_eggs_laid,
                   tgt.body_weight_g = NVL(p_body_wt_g, tgt.body_weight_g),
                   tgt.recorded_date = SYSDATE
    WHEN NOT MATCHED THEN
        INSERT (hen_id, week_no, eggs_laid, body_weight_g, recorded_date)
        VALUES (p_hen_id, p_week_no, p_eggs_laid, p_body_wt_g, SYSDATE);

    -- Convert eggs into commercial trays (floor division) and increment inventory
    p_trays_added := FLOOR(p_eggs_laid / v_tray_size);

    IF p_trays_added > 0 THEN
        UPDATE product_inventory
        SET stock_quantity = stock_quantity + p_trays_added
        WHERE product_id = 'P-EGG-LG'
        RETURNING stock_quantity INTO p_running_stock;
    ELSE
        SELECT stock_quantity INTO p_running_stock
        FROM product_inventory WHERE product_id = 'P-EGG-LG';
    END IF;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO sp_before_egg_rec;
        RAISE_APPLICATION_ERROR(-20021, 'Hen ID ' || p_hen_id || ' or product P-EGG-LG not found.');
    WHEN e_inactive_hen THEN
        RAISE_APPLICATION_ERROR(-20022, 'Cannot record eggs for hen ' || p_hen_id || ' with status ' || v_hen_status || '.');
    WHEN e_invalid_eggs THEN
        RAISE_APPLICATION_ERROR(-20023, 'Weekly eggs laid must be between 0 and 14.');
    WHEN OTHERS THEN
        ROLLBACK TO sp_before_egg_rec;
        RAISE_APPLICATION_ERROR(-20099, 'Error in sp_record_egg_collection: ' || SQLERRM);
END sp_record_egg_collection;
/
SHOW ERRORS PROCEDURE sp_record_egg_collection
