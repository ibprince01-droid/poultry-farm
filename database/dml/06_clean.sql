/*
================================================================================
SCRIPT      : 06_clean.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Cleans all staging tables (trims whitespace & CR characters,
              replaces '*' markers with NULL + damaged flag, parses decimal
              week offsets, checks duplicates) and logs exact row counts changed.
================================================================================
*/

SET DEFINE OFF
SET SERVEROUTPUT ON

DECLARE
    v_cnt NUMBER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== DATA CLEANING AUDIT REPORT ===');

    -- Step 1: Trim spaces & trailing CR (CHR(13)) from STG_EGG_CURVES
    UPDATE stg_egg_curves
    SET raw_diet = TRIM(REPLACE(raw_diet, CHR(13), '')),
        raw_hen  = TRIM(REPLACE(raw_hen, CHR(13), '')),
        raw_week = TRIM(REPLACE(raw_week, CHR(13), '')),
        raw_eggs = TRIM(REPLACE(raw_eggs, CHR(13), ''));
    v_cnt := SQL%ROWCOUNT;
    DBMS_OUTPUT.PUT_LINE('1. Trimmed/normalized STG_EGG_CURVES rows: ' || v_cnt);

    -- Step 2: Trim spaces & trailing CR from STG_BODY_WEIGHT
    UPDATE stg_body_weight
    SET raw_diet = TRIM(REPLACE(raw_diet, CHR(13), '')),
        raw_hen  = TRIM(REPLACE(raw_hen, CHR(13), '')),
        raw_week = TRIM(REPLACE(raw_week, CHR(13), '')),
        raw_bw   = TRIM(REPLACE(raw_bw, CHR(13), ''));
    v_cnt := SQL%ROWCOUNT;
    DBMS_OUTPUT.PUT_LINE('2. Trimmed/normalized STG_BODY_WEIGHT rows: ' || v_cnt);

    -- Step 3: Trim spaces & trailing CR from STG_FEED_INTAKE
    UPDATE stg_feed_intake
    SET raw_diet   = TRIM(REPLACE(raw_diet, CHR(13), '')),
        raw_week   = TRIM(REPLACE(raw_week, CHR(13), '')),
        raw_intake = TRIM(REPLACE(raw_intake, CHR(13), ''));
    v_cnt := SQL%ROWCOUNT;
    DBMS_OUTPUT.PUT_LINE('3. Trimmed/normalized STG_FEED_INTAKE rows: ' || v_cnt);

    -- Step 4: Trim spaces & trailing CR from STG_CLUTCHES
    UPDATE stg_clutches
    SET raw_diet     = TRIM(REPLACE(raw_diet, CHR(13), '')),
        raw_hen      = TRIM(REPLACE(raw_hen, CHR(13), '')),
        raw_week_dec = TRIM(REPLACE(raw_week_dec, CHR(13), '')),
        raw_egg_wt   = TRIM(REPLACE(raw_egg_wt, CHR(13), ''));
    v_cnt := SQL%ROWCOUNT;
    DBMS_OUTPUT.PUT_LINE('4. Trimmed/normalized STG_CLUTCHES rows: ' || v_cnt);

    -- Step 5: Handle '*' missing/damaged egg weight markers in STG_CLUTCHES
    UPDATE stg_clutches
    SET clean_egg_wt = NULL,
        is_damaged_flag = 'Y'
    WHERE raw_egg_wt = '*' OR raw_egg_wt IS NULL;
    v_cnt := SQL%ROWCOUNT;
    DBMS_OUTPUT.PUT_LINE('5. Converted "*" to NULL & flagged damaged eggs in STG_CLUTCHES: ' || v_cnt || ' rows');

    -- Step 6: Convert valid numeric egg weights in STG_CLUTCHES
    UPDATE stg_clutches
    SET clean_egg_wt = TO_NUMBER(raw_egg_wt),
        is_damaged_flag = 'N'
    WHERE raw_egg_wt <> '*' AND raw_egg_wt IS NOT NULL;
    v_cnt := SQL%ROWCOUNT;
    DBMS_OUTPUT.PUT_LINE('6. Converted valid numeric egg weights in STG_CLUTCHES: ' || v_cnt || ' rows');

    -- Step 7: Parse decimal week notation (e.g., '20.1' -> clean_week_no=20, clean_day_offset=1)
    -- Skip 1 unrecoverable row where raw_week_dec = '*' (stg_row_id = 2122)
    UPDATE stg_clutches
    SET clean_week_no = TRUNC(TO_NUMBER(raw_week_dec)),
        clean_day_offset = ROUND((TO_NUMBER(raw_week_dec) - TRUNC(TO_NUMBER(raw_week_dec))) * 10)
    WHERE REGEXP_LIKE(raw_week_dec, '^[0-9]+(\.[0-9]+)?$');
    v_cnt := SQL%ROWCOUNT;
    DBMS_OUTPUT.PUT_LINE('7. Parsed fractional week timestamps into integer week + day offset: ' || v_cnt || ' rows');

    SELECT COUNT(*) INTO v_cnt FROM stg_clutches WHERE clean_week_no IS NULL;
    DBMS_OUTPUT.PUT_LINE('   -> Excluded unrecoverable rows with missing Week ("*"): ' || v_cnt || ' row(s)');

    -- Step 8: Detect and flag any duplicate (diet, hen, week) rows in STG_EGG_CURVES
    UPDATE stg_egg_curves s
    SET is_dup_flag = 'Y'
    WHERE s.ROWID > (
        SELECT MIN(s2.ROWID)
        FROM stg_egg_curves s2
        WHERE s2.raw_diet = s.raw_diet
          AND s2.raw_hen  = s.raw_hen
          AND s2.raw_week = s.raw_week
    );
    v_cnt := SQL%ROWCOUNT;
    DBMS_OUTPUT.PUT_LINE('8. Duplicate rows detected & flagged in STG_EGG_CURVES: ' || v_cnt);

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('=== CLEANING COMPLETE ===');
END;
/
