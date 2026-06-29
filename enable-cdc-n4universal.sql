-- Script to Enable CDC on N4Universal Database
-- Run this script in SQL Server Management Studio (SSMS) or with:
-- sqlcmd -S localhost -U sa -P "Aimon@200" -i "C:\powerbi work\enable-cdc-n4universal.sql"

USE N4Universal;
GO

-- Step 1: Check if CDC is already enabled on the database
SELECT name, is_cdc_enabled
FROM sys.databases
WHERE name = 'N4Universal';
GO

-- Step 2: Enable CDC on the database (if not already enabled)
-- NOTE: SQL Server Agent MUST be running for CDC to work
IF NOT EXISTS (SELECT 1 FROM sys.databases WHERE name = 'N4Universal' AND is_cdc_enabled = 1)
BEGIN
    EXEC sys.sp_cdc_enable_db;
    PRINT 'CDC enabled on N4Universal database';
END
ELSE
BEGIN
    PRINT 'CDC is already enabled on N4Universal database';
END
GO

-- Step 3: List all user tables in the database
PRINT '';
PRINT '=== Available Tables in N4Universal ===';
SELECT
    SCHEMA_NAME(schema_id) AS SchemaName,
    name AS TableName,
    CASE
        WHEN is_tracked_by_cdc = 1 THEN 'YES'
        ELSE 'NO'
    END AS CDC_Enabled
FROM sys.tables
WHERE is_ms_shipped = 0
ORDER BY SCHEMA_NAME(schema_id), name;
GO

-- Step 4: Check which tables already have CDC enabled
PRINT '';
PRINT '=== Tables with CDC Already Enabled ===';
SELECT
    ct.source_schema,
    ct.source_name,
    ct.capture_instance,
    ct.create_date
FROM cdc.change_tables ct
ORDER BY ct.source_schema, ct.source_name;
GO

-- Step 5: Template to enable CDC on additional tables
-- Uncomment and modify the lines below for your specific tables:

/*
-- Example: Enable CDC on a table
EXEC sys.sp_cdc_enable_table
    @source_schema = N'dbo',
    @source_name   = N'YourTableName',  -- Replace with your actual table name
    @role_name     = NULL,
    @supports_net_changes = 1;
GO

-- Enable CDC on multiple tables - Add as many as you need:
EXEC sys.sp_cdc_enable_table
    @source_schema = N'dbo',
    @source_name   = N'TableName1',
    @role_name     = NULL,
    @supports_net_changes = 1;

EXEC sys.sp_cdc_enable_table
    @source_schema = N'dbo',
    @source_name   = N'TableName2',
    @role_name     = NULL,
    @supports_net_changes = 1;

EXEC sys.sp_cdc_enable_table
    @source_schema = N'dbo',
    @source_name   = N'TableName3',
    @role_name     = NULL,
    @supports_net_changes = 1;
*/

-- Step 6: Verify CDC is working
PRINT '';
PRINT '=== Verifying CDC Setup ===';
PRINT 'Database CDC Status:';
SELECT name, is_cdc_enabled FROM sys.databases WHERE name = 'N4Universal';
PRINT '';
PRINT 'SQL Server Agent Status (MUST be running):';
SELECT
    CASE
        WHEN dss.[status] = 4 THEN 'Running'
        ELSE 'NOT Running - START IT!'
    END AS AgentStatus
FROM master.dbo.syssubsystems dss
WHERE dss.subsystem_id = 1;



