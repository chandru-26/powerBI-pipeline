-- ================================================================
-- INSERT TEST DATA FOR CDC PIPELINE - RUN IN SSMS
-- Database: N4Universal
-- Purpose: Insert test data and verify CDC pipeline to Power BI
-- ================================================================

USE N4Universal;
GO

-- ================================================================
-- STEP 1: Insert Sample EDI Error Records
-- ================================================================

PRINT '================================================================================';
PRINT 'INSERTING TEST DATA INTO edi_error TABLE';
PRINT '================================================================================';
PRINT '';

-- Insert Test Record #1: Connection Error
INSERT INTO edi_error (
    ediproc_gkey,
    editran_gkey,
    msg_key,
    msg_parms,
    msg_field,
    severity,
    created,
    creator,
    changed,
    changer,
    msg_parms_string,
    is_active,
    err_alert
)
VALUES (
    57042,                                               -- ediproc_gkey
    10001,                                               -- editran_gkey
    'EDI_CONNECTION_ERROR',                              -- msg_key
    'Failed to connect to trading partner',              -- msg_parms
    'connection_url',                                    -- msg_field
    'ERROR',                                             -- severity
    GETDATE(),                                           -- created
    'SYSTEM',                                            -- creator
    GETDATE(),                                           -- changed
    'SYSTEM',                                            -- changer
    'Connection timeout after 30 seconds - Retry failed', -- msg_parms_string
    1,                                                   -- is_active
    'Alert: Trading Partner Connection Down'            -- err_alert
);

PRINT '✓ Test Record #1 inserted - EDI Connection Error';

-- Insert Test Record #2: Data Validation Error
INSERT INTO edi_error (
    ediproc_gkey,
    editran_gkey,
    msg_key,
    msg_parms,
    msg_field,
    severity,
    created,
    creator,
    changed,
    changer,
    msg_parms_string,
    is_active,
    err_alert
)
VALUES (
    57043,
    10002,
    'EDI_VALIDATION_ERROR',
    'Invalid data format in field',
    'container_number',
    'WARNING',
    GETDATE(),
    'VALIDATOR',
    GETDATE(),
    'VALIDATOR',
    'Container number must be 11 characters - received: ABC123',
    1,
    'Data Validation Required'
);

PRINT '✓ Test Record #2 inserted - Validation Warning';

-- Insert Test Record #3: Processing Success (INFO level)
INSERT INTO edi_error (
    ediproc_gkey,
    msg_key,
    severity,
    created,
    creator,
    msg_parms_string,
    is_active
)
VALUES (
    57044,
    'EDI_PROCESS_SUCCESS',
    'INFO',
    GETDATE(),
    'PROCESSOR',
    'EDI batch processed successfully - 150 records',
    1
);

PRINT '✓ Test Record #3 inserted - Processing Info';

-- Insert Test Record #4: Critical System Error
INSERT INTO edi_error (
    ediproc_gkey,
    msg_key,
    msg_parms_string,
    severity,
    created,
    creator,
    is_active,
    err_alert
)
VALUES (
    57045,
    'EDI_SYSTEM_ERROR',
    'Database connection pool exhausted - Unable to acquire connection',
    'ERROR',
    GETDATE(),
    'SYSTEM',
    1,
    'CRITICAL: System Resources Low'
);

PRINT '✓ Test Record #4 inserted - Critical Error';
PRINT '';

-- ================================================================
-- STEP 2: Verify Inserts in SQL Server
-- ================================================================

PRINT '================================================================================';
PRINT 'VERIFICATION: Latest Records in SQL Server';
PRINT '================================================================================';
PRINT '';

SELECT TOP 10
    gkey,
    ediproc_gkey,
    editran_gkey,
    msg_key,
    severity,
    CONVERT(VARCHAR(19), created, 120) AS created_timestamp,
    creator,
    msg_parms_string,
    is_active,
    err_alert
FROM edi_error
ORDER BY gkey DESC;

PRINT '';
PRINT '================================================================================';
PRINT 'CDC PIPELINE STATUS';
PRINT '================================================================================';
PRINT '';

-- Check CDC status
IF EXISTS (SELECT 1 FROM sys.databases WHERE name = 'N4Universal' AND is_cdc_enabled = 1)
BEGIN
    PRINT '✓ CDC is ENABLED on N4Universal database';
END
ELSE
BEGIN
    PRINT '✗ WARNING: CDC is NOT enabled on N4Universal database';
END

-- Check if edi_error table has CDC enabled
IF EXISTS (SELECT 1 FROM cdc.change_tables WHERE source_object_id = OBJECT_ID('dbo.edi_error'))
BEGIN
    PRINT '✓ CDC is ENABLED on edi_error table';

    -- Get CDC table name
    DECLARE @cdc_table_name NVARCHAR(270);
    SELECT @cdc_table_name = QUOTENAME(capture_instance) + '_CT'
    FROM cdc.change_tables
    WHERE source_object_id = OBJECT_ID('dbo.edi_error');

    PRINT '✓ CDC Capture Instance: ' + @cdc_table_name;
END
ELSE
BEGIN
    PRINT '✗ WARNING: CDC is NOT enabled on edi_error table';
END

PRINT '';
PRINT '================================================================================';
PRINT 'NEXT STEPS - VERIFY COMPLETE PIPELINE';
PRINT '================================================================================';
PRINT '';
PRINT '1. CHECK PRODUCER LOGS:';
PRINT '   - Should show "Message delivered to edi_error_events"';
PRINT '   - Look for LSN (Log Sequence Number) updates';
PRINT '';
PRINT '2. CHECK KAFKA (http://localhost:8080):';
PRINT '   - Topic: edi_error_events';
PRINT '   - Should have 4 new messages';
PRINT '';
PRINT '3. CHECK CONSUMER OUTPUT:';
PRINT '   - File: C:\powerbi work\pentaho\staging\edi_error_events.csv';
PRINT '   - Should contain the new records';
PRINT '';
PRINT '4. CHECK POSTGRESQL:';
PRINT '   - Run: SELECT * FROM edi_error_analytics ORDER BY id DESC LIMIT 10;';
PRINT '   - Should show new records with cdc_operation = ''INSERT''';
PRINT '';
PRINT '5. CHECK POWER BI:';
PRINT '   - Refresh dataset connection to PostgreSQL';
PRINT '   - Verify new records appear in visualizations';
PRINT '';
PRINT '================================================================================';
GO

