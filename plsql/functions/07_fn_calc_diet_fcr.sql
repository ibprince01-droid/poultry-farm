/*
================================================================================
SCRIPT      : 07_fn_calc_diet_fcr.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Calculation function computing Feed Conversion Ratio (FCR = kg
              feed consumed per kg egg mass produced) for a dietary CP regime.
================================================================================
*/

SET DEFINE OFF

CREATE OR REPLACE FUNCTION fn_calc_diet_fcr (
    p_diet_id IN diet.diet_id%TYPE
) RETURN NUMBER
IS
    v_diet_exists     NUMBER;
    v_total_feed_kg   NUMBER := 0;
    v_total_egg_kg    NUMBER := 0;
    v_hen_count       NUMBER := 0;
    v_avg_egg_wt_g    NUMBER := 0;
    v_total_eggs      NUMBER := 0;
    e_diet_missing    EXCEPTION;
BEGIN
    SELECT COUNT(*) INTO v_diet_exists FROM diet WHERE diet_id = p_diet_id;
    IF v_diet_exists = 0 THEN
        RAISE e_diet_missing;
    END IF;

    SELECT COUNT(*) INTO v_hen_count FROM hen WHERE diet_id = p_diet_id;

    -- Total feed consumed (g/day * 7 days * hen count / 1000g/kg)
    SELECT NVL(SUM(daily_intake_g * 7 * v_hen_count), 0) / 1000
    INTO v_total_feed_kg
    FROM feed_intake
    WHERE diet_id = p_diet_id;

    -- Total eggs produced and average egg weight for hens on this diet
    SELECT NVL(SUM(ep.eggs_laid), 0)
    INTO v_total_eggs
    FROM egg_production ep
    JOIN hen h ON ep.hen_id = h.hen_id
    WHERE h.diet_id = p_diet_id;

    SELECT NVL(AVG(c.egg_weight_g), 60)
    INTO v_avg_egg_wt_g
    FROM clutch_observation c
    JOIN hen h ON c.hen_id = h.hen_id
    WHERE h.diet_id = p_diet_id AND c.egg_weight_g IS NOT NULL;

    v_total_egg_kg := (v_total_eggs * v_avg_egg_wt_g) / 1000;

    IF v_total_egg_kg <= 0 THEN
        RETURN 0;
    END IF;

    RETURN ROUND(v_total_feed_kg / v_total_egg_kg, 3);
EXCEPTION
    WHEN e_diet_missing THEN
        RAISE_APPLICATION_ERROR(-20012, 'Diet ID ' || p_diet_id || ' does not exist.');
    WHEN ZERO_DIVIDE THEN
        RETURN 0;
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected error in fn_calc_diet_fcr: ' || SQLERRM);
END fn_calc_diet_fcr;
/
SHOW ERRORS FUNCTION fn_calc_diet_fcr
