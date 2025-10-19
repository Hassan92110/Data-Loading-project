--loading data using cli
create database project_db
use database project_db

create table customer_details(
        first_name string,
        last_name string,
        address string,
        state string,
        city string
)

select * from customer_details;
create or replace  file format file_format_cli
 type = 'CSV'
 field_delimiter = '|'
 skip_header =1;

create or replace stage snow_cli_stage
file_format = file_format_cli;

desc stage snow_cli_stage;
list @snow_cli_stage;


put 'file:///D:\snowflake\snowflake-data-ingestion\data/customer_detail.csv'
    @snow_cli_stage
    auto_compress = True;

    copy into CUSTOMER_DETAILS
    from @snow_cli_stage
    file_format = file_format_cli
    on_error = 'skip_file';

    select * from customer_details;

    USE ROLE ACCOUNTADMIN;
GRANT CREATE INTEGRATION ON ACCOUNT TO SYSADMIN;
USE ROLE SYSADMIN;

CREATE OR REPLACE STORAGE INTEGRATION S3_INTEGRATION
  TYPE = EXTERNAL_STAGE
  STORAGE_PROVIDER = 'S3'
  STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::968626155769:role/snowflake-role-home'
  ENABLED = TRUE
  STORAGE_ALLOWED_LOCATIONS = ('s3://snowflake-bucket-waseem');

USE ROLE ACCOUNTADMIN;
GRANT USAGE ON INTEGRATION S3_INTEGRATION TO ROLE SYSADMIN;
USE ROLE SYSADMIN;

-- valdating integration
DESC INTEGRATION S3_INTEGRATION;

CREATE OR REPLACE STORAGE INTEGRATION S3_INTEGRATION
  TYPE = EXTERNAL_STAGE
  STORAGE_PROVIDER = 'S3'
  STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::968626155769:role/snowflake-role-home'
  ENABLED = TRUE
  STORAGE_ALLOWED_LOCATIONS = ('s3://snowflake-bucket-waseem');


USE ROLE ACCOUNTADMIN;
GRANT USAGE ON INTEGRATION S3_INTEGRATION TO ROLE SYSADMIN;
USE ROLE SYSADMIN;

-- valdating integration
DESC INTEGRATION S3_INTEGRATION;

-- Grant SYSADMIN usage and create privileges on the database and schema
USE ROLE ACCOUNTADMIN;
GRANT USAGE ON DATABASE PROJECT_DB TO ROLE SYSADMIN;
GRANT USAGE ON SCHEMA PROJECT_DB.PUBLIC TO ROLE SYSADMIN;
GRANT CREATE STAGE ON SCHEMA PROJECT_DB.PUBLIC TO ROLE SYSADMIN;

USE ROLE SYSADMIN;

CREATE OR REPLACE STAGE S3_INTEGRATEION_BULK_COPY_TESLA_STOCKS
  STORAGE_INTEGRATION = S3_INTEGRATION
  URL = 's3://snowflake-bucket-waseem/input-data/TSLA.csv'
  FILE_FORMAT = (TYPE = 'CSV', FIELD_DELIMITER=',', SKIP_HEADER=1);

LIST @S3_INTEGRATEION_BULK_COPY_TESLA_STOCKS;

TRUNCATE TABLE TESLA_STOCKS;
SELECT * FROM TESLA_STOCKS;

COPY INTO TESLA_STOCKS FROM @S3_INTEGRATEION_BULK_COPY_TESLA_STOCKS;

SELECT * FROM TESLA_STOCKS;


-- Loading data using Snow Pipe
--===============================

-- 1. Stage the data
-- 2. Test the copy command
-- 3. Create pipe
-- 4. Configure cloud event / call snow pipe rest API

-- truncating data again
TRUNCATE TABLE TESLA_STOCKS;

-- dropping previously create integration & stage
DROP STORAGE INTEGRATION S3_INTEGRATION;
DROP STAGE S3_INTEGRATEION_BULK_COPY_TESLA_STOCKS;

-- HELP: https://docs.snowflake.com/en/user-guide/data-load-s3-config-storage-integration
-- Step 1: Configure access permissions (policy) for the S3 bucket
-- Step 2: Create the IAM Role in AWS and attach above policy you created.

-- Step 3: Create a Cloud Storage Integration in Snowflake
CREATE OR REPLACE STORAGE INTEGRATION S3_TESLA_INTEGRATION
  TYPE = EXTERNAL_STAGE
  STORAGE_PROVIDER = 'S3'
  STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::968626155769:role/snowflake-role-home'
  ENABLED = TRUE
  STORAGE_ALLOWED_LOCATIONS = ('s3://snowflake-bucket-waseem');
  
-- Step 4: Retrieve the AWS IAM User for your Snowflake Account
DESC INTEGRATION S3_TESLA_INTEGRATION;

-- Step 5: Grant the IAM User Permissions to Access Bucket Objects
-- STORAGE_AWS_ROLE_ARN 
-- STORAGE_AWS_EXTERNAL_ID

-- Step 6: Create file format for external stage
CREATE OR REPLACE FILE FORMAT S3_TESLA_STAGE_FORMAT
    TYPE= 'CSV'
    FIELD_DELIMITER=','
    SKIP_HEADER=1;

drop 
    
-- Step 6: Create an external stage using file format createbavove
CREATE or REPLACE STAGE S3_TESLA_STAGE
  STORAGE_INTEGRATION = S3_TESLA_INTEGRATION
  URL = 's3://snowflake-bucket-waseem/'
  FILE_FORMAT = S3_TESLA_STAGE_FORMAT;

-- Step 7: Create a COPY Into Command
-- HELP: https://docs.snowflake.com/en/user-guide/data-load-s3-copy

COPY INTO TESLA_STOCKS FROM @S3_TESLA_STAGE;

-- validating & dropping again for pip
SELECT * FROM TESLA_STOCKS;
TRUNCATE TABLE TESLA_STOCKS;

--  Creating Pipe 
CREATE OR REPLACE PIPE S3_TESLA_PIPE
AUTO_INGEST=TRUE
AS
COPY INTO TESLA_STOCKS FROM @S3_TESLA_STAGE;

-- Configure cloud event / call snow pipe rest API (S3_TESLA_EVENT_NOTICTATION)
SHOW PIPES;

-- Data should be there auotmatically
SELECT * FROM TESLA_STOCKS;

-- DROPPING PIPE
DROP PIPE S3_TESLA_PIPE;


----------------
-- TIME TRAVEL
----------------
SELECT * FROM TESLA_STOCKS order by DATE desc;

-- dropping & getting back the table (time travel)
DROP TABLE TESLA_STOCKS;
UNDROP TABLE TESLA_STOCKS;

-- updating values
UPDATE TESLA_STOCKS SET OPEN_VALUE=200 WHERE DATE = '2022-08-01';

-- getting data beofre last upodate query
SELECT * FROM TESLA_STOCKS BEFORE (statement => '01bf29a2-0000-340c-005a-1e0b0004014a') ORDER BY DATE DESC;