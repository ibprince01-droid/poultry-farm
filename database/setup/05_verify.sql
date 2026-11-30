

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON


SPOOL ../../screenshots/phase3_verification_output.txt

PROMPT ========================================================================
PROMPT VERIFICATION 1: CHECK PDB EXISTENCE AND OPEN STATUS
PROMPT ========================================================================
ALTER SESSION SET CONTAINER = CDB$ROOT;

COLUMN con_id FORMAT 999
COLUMN name FORMAT A32
COLUMN open_mode FORMAT A15
COLUMN restricted FORMAT A12
COLUMN open_time FORMAT A32

SELECT con_id, name, open_mode, restricted, open_time 
FROM v$pdbs 
WHERE name = UPPER('d_20252ima067_prince_pltry_db');

PROMPT ========================================================================
PROMPT CONFIGURE AND VERIFY ENTERPRISE MANAGER EXPRESS HTTPS PORT (PORT: 5567)
PROMPT (Student ID: 20252IMA067 -> Port 5567)
PROMPT ========================================================================
ALTER SESSION SET CONTAINER = d_20252ima067_prince_pltry_db;


EXEC DBMS_XDB_CONFIG.SETHTTPSPORT(5567);


SELECT DBMS_XDB_CONFIG.GETHTTPSPORT() AS em_express_https_port FROM dual;

PROMPT Access EM Express at: https://localhost:5567/em

PROMPT ========================================================================
PROMPT VERIFICATION 2: ADMIN USER (PRINCE_ADMIN) DEFAULT & TEMPORARY TABLESPACES
PROMPT ========================================================================
COLUMN username FORMAT A20
COLUMN account_status FORMAT A16
COLUMN default_tablespace FORMAT A20
COLUMN temporary_tablespace FORMAT A20

SELECT username, account_status, default_tablespace, temporary_tablespace, created 
FROM dba_users 
WHERE username = 'PRINCE_ADMIN';

COLUMN grantee FORMAT A20
COLUMN granted_role FORMAT A25
SELECT grantee, granted_role, admin_option, default_role 
FROM dba_role_privs 
WHERE grantee = 'PRINCE_ADMIN';

PROMPT ========================================================================
PROMPT VERIFICATION 3: TABLESPACE STORAGE SIZES, AUTOEXTEND & MAX SIZES
PROMPT ========================================================================
COLUMN tablespace_name FORMAT A20
COLUMN file_name FORMAT A60
COLUMN current_size_mb FORMAT 999,990.99
COLUMN autoextensible FORMAT A14
COLUMN increment_mb FORMAT 999,990.99
COLUMN max_size_mb FORMAT 999,990.99

SELECT tablespace_name, 
       file_name, 
       bytes / (1024*1024) AS current_size_mb, 
       autoextensible,
       increment_by * (SELECT value FROM v$parameter WHERE name='db_block_size') / (1024*1024) AS increment_mb,
       maxbytes / (1024*1024) AS max_size_mb
FROM dba_data_files 
WHERE tablespace_name IN ('POULTRY_DATA', 'POULTRY_IDX')
UNION ALL
SELECT tablespace_name, 
       file_name, 
       bytes / (1024*1024) AS current_size_mb, 
       autoextensible,
       increment_by * (SELECT value FROM v$parameter WHERE name='db_block_size') / (1024*1024) AS increment_mb,
       maxbytes / (1024*1024) AS max_size_mb
FROM dba_temp_files 
WHERE tablespace_name = 'POULTRY_TEMP';

PROMPT ========================================================================
PROMPT VERIFICATION 4: USER QUOTAS ON TABLESPACES
PROMPT ========================================================================
COLUMN username FORMAT A20
COLUMN tablespace_name FORMAT A20
SELECT username, tablespace_name, bytes, max_bytes 
FROM dba_ts_quotas 
WHERE username = 'PRINCE_ADMIN';

PROMPT ========================================================================
PROMPT VERIFICATION 5: DATABASE ARCHIVE LOG MODE
PROMPT ========================================================================
ALTER SESSION SET CONTAINER = CDB$ROOT;

COLUMN name FORMAT A15
COLUMN log_mode FORMAT A15
COLUMN open_mode FORMAT A20
SELECT dbid, name, log_mode, open_mode 
FROM v$database;

ARCHIVE LOG LIST;

PROMPT ========================================================================
PROMPT VERIFICATION COMPLETE
PROMPT ========================================================================
SPOOL OFF
