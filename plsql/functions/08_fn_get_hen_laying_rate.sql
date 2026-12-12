/*
================================================================================
SCRIPT      : 08_fn_get_hen_laying_rate.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Calculation function returning hen-day laying rate percentage (%)
              across all observed weeks for a specific bird.
================================================================================
*/

SET DEFINE OFF

CREATE OR REPLACE FUNCTION fn_get_hen_laying_rate (
    p_hen_id IN hen.hen_id%TYPE
) RETURN NUMBER
IS
    v_hen_exists NUMBER;
    v_total_eggs NUMBER := 0;
    v_weeks      NUMBER := 0;
    e_hen_missing EXCEPTION;
BEGIN
    SELECT COUNT(*) INTO v_hen_exists FROM hen WHERE hen_id = p_hen_id;
    IF v_hen_exists = 0 THEN
        RAISE e_hen_missing;
    END IF;

    SELECT NVL(SUM(eggs_laid), 0), COUNT(*)
    INTO v_total_eggs, v_weeks
    FROM egg_production
    WHERE hen_id = p_hen_id;

    IF v_weeks = 0 THEN
        RETURN 0;
    END IF;

    RETURN ROUND((v_total_eggs / (v_weeks * 7)) * 100, 2);
EXCEPTION
    WHEN e_hen_missing THEN
        RAISE_APPLICATION_ERROR(-20013, 'Hen ID ' || p_hen_id || ' does not exist in HEN registry.');
    WHEN ZERO_DIVIDE THEN
        RETURN 0;
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected error in fn_get_hen_laying_rate: ' || SQLERRM);
END fn_get_hen_laying_rate;
/
SHOW ERRORS FUNCTION fn_get_hen_laying_rate
