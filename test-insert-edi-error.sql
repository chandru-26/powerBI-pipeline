-- ================================================================
-- INSERT TEST DATA INTO edi_error TABLE
-- N4Universal Database - CDC Pipeline Test
-- ================================================================

USE N4Universal;
GO

-- Test Insert #1: Basic error message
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
    57042,                                     -- ediproc_gkey (EDI process key)
    NULL,                                      -- editran_gkey (optional)
    'TEST_CDC_PIPELINE_ERROR',                 -- msg_key
    'Test error from CDC pipeline',            -- msg_parms
    'test_field',                              -- msg_field
    'ERROR',                                   -- severity (ERROR, WARNING, INFO)
    GETDATE(),                                 -- created
    'CDC_TEST',                                -- creator
    GETDATE(),                                 -- changed
    'CDC_TEST',                                -- changer
    'This is a test message for CDC pipeline', -- msg_parms_string
    1,                                         -- is_active (1=active, 0=inactive)
    'CDC Pipeline Test Alert'                  -- err_alert
);
GO

-- Test Insert #2: Another error type
INSERT INTO edi_error (
    ediproc_gkey,
    msg_key,
    severity,
    created,
    creator,
    is_active
)
VALUES (
    57042,
    'INVALID_DATA_FORMAT',
    'WARNING',
    GETDATE(),
    'CDC_TEST',
    1
);
GO

-- Test Insert #3: Critical error
INSERT INTO edi_error (
    ediproc_gkey,
    msg_key,
    msg_parms_string,
    severity,
    created,
    creator,
    is_active
)
VALUES (
    57042,
    'CONNECTION_TIMEOUT',
    'Connection to external system timed out after 30 seconds',
    'ERROR',
    GETDATE(),
    'CDC_TEST',
    1
);
GO

-- Verify the inserts (get the last 3 records)
SELECT TOP 3
    gkey,
    ediproc_gkey,
    msg_key,
    severity,
    created,
    creator
FROM edi_error
ORDER BY gkey DESC;
GO

PRINT '';
PRINT '✓ Test data inserted successfully!';
PRINT 'Note: Within ~5 seconds, the CDC Producer will detect these changes';
PRINT 'and publish them to Kafka topic: edi_error_events';
PRINT '';
PRINT 'Check progress:';
PRINT '1. Producer logs - Should show "Message delivered to edi_error_events"';
PRINT '2. Kafka UI - http://localhost:8080 - Look for messages in edi_error_events topic';
PRINT '3. Consumer output - CSV file at: C:\powerbi work\pentaho\staging\edi_error_events.csv';
GO


