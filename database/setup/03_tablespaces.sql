
ALTER SESSION SET CONTAINER = d_20252ima067_prince_pltry_db;


CREATE TABLESPACE poultry_data
  DATAFILE SIZE 100M 
  AUTOEXTEND ON NEXT 10M MAXSIZE 1G
  EXTENT MANAGEMENT LOCAL 
  SEGMENT SPACE MANAGEMENT AUTO;


CREATE TABLESPACE poultry_idx
  DATAFILE SIZE 50M 
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M
  EXTENT MANAGEMENT LOCAL 
  SEGMENT SPACE MANAGEMENT AUTO;


CREATE TEMPORARY TABLESPACE poultry_temp
  TEMPFILE SIZE 50M 
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M
  EXTENT MANAGEMENT LOCAL;


ALTER USER prince_admin DEFAULT TABLESPACE poultry_data;
ALTER USER prince_admin TEMPORARY TABLESPACE poultry_temp;


ALTER USER prince_admin QUOTA UNLIMITED ON poultry_data;
ALTER USER prince_admin QUOTA UNLIMITED ON poultry_idx;


COLUMN tablespace_name FORMAT A20
COLUMN file_name FORMAT A55
COLUMN bytes_mb FORMAT 999,990.99
COLUMN maxbytes_mb FORMAT 999,990.99
COLUMN autoextensible FORMAT A14

SELECT tablespace_name, 
       file_name, 
       bytes / (1024*1024) AS bytes_mb, 
       maxbytes / (1024*1024) AS maxbytes_mb, 
       autoextensible 
FROM dba_data_files 
WHERE tablespace_name IN ('POULTRY_DATA', 'POULTRY_IDX')
UNION ALL
SELECT tablespace_name, 
       file_name, 
       bytes / (1024*1024) AS bytes_mb, 
       maxbytes / (1024*1024) AS maxbytes_mb, 
       autoextensible 
FROM dba_temp_files 
WHERE tablespace_name = 'POULTRY_TEMP';

COLUMN username FORMAT A20
COLUMN tablespace_name FORMAT A20
SELECT username, tablespace_name, bytes, max_bytes 
FROM dba_ts_quotas 
WHERE username = 'PRINCE_ADMIN';
