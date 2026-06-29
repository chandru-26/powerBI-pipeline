-- ================================================================
-- INSERT TEST DATA DIRECTLY INTO POSTGRESQL
-- For testing Power BI connection
-- ================================================================

-- Insert sample records
INSERT INTO edi_error_analytics (
    gkey, ediproc_gkey, msg_key, severity, created, creator,
    msg_parms_string, is_active, cdc_operation
) VALUES
(55, 10001, 'CONNECTION_ERROR', 'ERROR', NOW() - INTERVAL '2 hours', 'SYSTEM', 'Database connection timeout', true, 'INSERT'),
(248, 10002, 'VALIDATION_ERROR', 'WARNING', NOW() - INTERVAL '1 hour', 'VALIDATOR', 'Invalid data format', true, 'INSERT'),
(248, 10003, 'DATA_ERROR', 'ERROR', NOW() - INTERVAL '30 minutes', 'PROCESSOR', 'Duplicate record detected', true, 'INSERT'),
(350, 10004, 'PROCESS_SUCCESS', 'INFO', NOW() - INTERVAL '15 minutes', 'SYSTEM', 'Batch processed successfully', true, 'INSERT'),
(55, 10005, 'TIMEOUT_ERROR', 'ERROR', NOW() - INTERVAL '5 minutes', 'SYSTEM', 'Connection timeout retry failed', true, 'INSERT');

-- Verify inserts
SELECT
    id,
    gkey,
    msg_key,
    severity,
    created,
    creator
FROM edi_error_analytics
ORDER BY id;

-- Check for duplicates (this is NORMAL - gkey can have duplicates!)
SELECT
    gkey,
    COUNT(*) as occurrence_count,
    STRING_AGG(msg_key, ', ') as error_types
FROM edi_error_analytics
GROUP BY gkey
ORDER BY gkey;

-- Summary
SELECT
    'Total Records' as metric,
    COUNT(*)::text as value
FROM edi_error_analytics
UNION ALL
SELECT
    'Unique GKeys' as metric,
    COUNT(DISTINCT gkey)::text as value
FROM edi_error_analytics
UNION ALL
SELECT
    'ERROR Count' as metric,
    COUNT(*)::text as value
FROM edi_error_analytics
WHERE severity = 'ERROR';

