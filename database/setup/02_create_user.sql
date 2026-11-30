
ALTER SESSION SET CONTAINER = d_20252ima067_prince_pltry_db;


CREATE USER prince_admin IDENTIFIED BY prince;


GRANT DBA TO prince_admin;
GRANT CONNECT, RESOURCE TO prince_admin;
GRANT CREATE SESSION TO prince_admin;
GRANT UNLIMITED TABLESPACE TO prince_admin;


COLUMN username FORMAT A20
COLUMN account_status FORMAT A15
COLUMN default_tablespace FORMAT A20
COLUMN temporary_tablespace FORMAT A20
SELECT username, account_status, default_tablespace, temporary_tablespace, created
FROM all_users 
WHERE username = 'PRINCE_ADMIN';

COLUMN granted_role FORMAT A25
SELECT granted_role, admin_option, default_role 
FROM dba_role_privs 
WHERE grantee = 'PRINCE_ADMIN';
