/*
================================================================================
SCRIPT      : 05_fn_get_config_value.sql
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Lookup function retrieving dynamic business constants from
              APP_CONFIG to eliminate hardcoded magic values in PL/SQL.
================================================================================
*/

SET DEFINE OFF

CREATE OR REPLACE FUNCTION fn_get_config_value (
    p_config_key IN app_config.config_key%TYPE
) RETURN app_config.config_value%TYPE
IS
    v_value app_config.config_value%TYPE;
BEGIN
    IF p_config_key IS NULL THEN
        RAISE_APPLICATION_ERROR(-20010, 'Configuration key cannot be NULL.');
    END IF;

    SELECT config_value
    INTO v_value
    FROM app_config
    WHERE config_key = UPPER(TRIM(p_config_key));

    RETURN v_value;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20011, 'Configuration key "' || p_config_key || '" not found in APP_CONFIG.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected error in fn_get_config_value: ' || SQLERRM);
END fn_get_config_value;
/
SHOW ERRORS FUNCTION fn_get_config_value
