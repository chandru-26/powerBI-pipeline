-- ================================================================
-- VERIFY DATA IN POSTGRESQL FOR POWER BI
-- Run this in PostgreSQL (pgAdmin or psql)
-- Connection: analytics_db database, analytics_user
-- ================================================================

-- Connect to database (if using psql command line)
-- psql -U analytics_user -d analytics_db

-- OR run via Docker:
-- docker exec -it postgres_analytics psql -U analytics_user -d analytics_db

-- ================================================================
-- Check latest records in the main table
-- ================================================================
SELECT
    id,
    gkey,
    msg_key as error_code,
    severity,
    created as error_date,
    msg_parms_string as error_message,
    cdc_operation,
    inserted_at as received_at
FROM edi_error_analytics
ORDER BY id DESC
LIMIT 10;

-- ================================================================
-- Check the Power BI view
-- ================================================================
SELECT
    id,
    gkey,
    error_code,
    severity,
    severity_level,
    error_date,
    error_message,
    operation_type,
    analytics_timestamp
FROM vw_edi_error_summary
ORDER BY id DESC
LIMIT 10;

-- ================================================================
-- Summary Statistics (Great for Power BI Dashboard)
-- ================================================================

-- Count by Severity
SELECT
    severity,
    COUNT(*) as count,
    MIN(created) as first_occurrence,
    MAX(created) as last_occurrence
FROM edi_error_analytics
GROUP BY severity
ORDER BY
    CASE severity
        WHEN 'ERROR' THEN 1
        WHEN 'WARNING' THEN 2
        WHEN 'INFO' THEN 3
        ELSE 4
    END;

-- Count by Error Code
SELECT
    msg_key as error_code,
    severity,
    COUNT(*) as occurrence_count,
    MAX(created) as last_seen
FROM edi_error_analytics
GROUP BY msg_key, severity
ORDER BY occurrence_count DESC
LIMIT 20;

-- Recent Activity (Last 24 hours)
SELECT
    DATE_TRUNC('hour', created) as hour,
    severity,
    COUNT(*) as errors_count
FROM edi_error_analytics
WHERE created >= NOW() - INTERVAL '24 hours'
GROUP BY DATE_TRUNC('hour', created), severity
ORDER BY hour DESC;

-- CDC Operations Summary
SELECT
    cdc_operation,
    COUNT(*) as count,
    MAX(kafka_timestamp) as last_processed
FROM edi_error_analytics
GROUP BY cdc_operation;

-- Data Freshness Check
SELECT
    'Latest Insert Time' as metric,
    MAX(inserted_at) as value
FROM edi_error_analytics
UNION ALL
SELECT
    'Total Records' as metric,
    COUNT(*)::text as value
FROM edi_error_analytics
UNION ALL
SELECT
    'Active Errors' as metric,
    COUNT(*)::text as value
FROM edi_error_analytics
WHERE is_active = true;


