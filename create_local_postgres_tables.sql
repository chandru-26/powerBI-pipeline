-- Create EDI Error Analytics Table for Power BI
-- Local PostgreSQL Database: n4_analytics

CREATE TABLE IF NOT EXISTS edi_error_analytics (
    id SERIAL PRIMARY KEY,

    -- Original edi_error fields
    gkey BIGINT,
    ediproc_gkey BIGINT,
    editran_gkey BIGINT,
    msg_key VARCHAR(255),
    msg_parms TEXT,
    msg_field VARCHAR(255),
    severity VARCHAR(50),
    created TIMESTAMP,
    creator VARCHAR(30),
    changed TIMESTAMP,
    changer VARCHAR(30),
    msg_parms_string TEXT,
    is_active BOOLEAN,
    err_alert VARCHAR(255),

    -- CDC metadata
    cdc_operation VARCHAR(20),
    cdc_lsn VARCHAR(50),

    -- Tracking timestamps
    kafka_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    inserted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for better query performance
CREATE INDEX IF NOT EXISTS idx_edi_error_gkey ON edi_error_analytics(gkey);
CREATE INDEX IF NOT EXISTS idx_edi_error_severity ON edi_error_analytics(severity);
CREATE INDEX IF NOT EXISTS idx_edi_error_created ON edi_error_analytics(created);
CREATE INDEX IF NOT EXISTS idx_edi_error_msg_key ON edi_error_analytics(msg_key);
CREATE INDEX IF NOT EXISTS idx_edi_error_inserted_at ON edi_error_analytics(inserted_at);

-- Create view for Power BI (simplified columns)
CREATE OR REPLACE VIEW vw_edi_error_summary AS
SELECT
    id,
    gkey,
    msg_key as error_code,
    severity,
    created as error_date,
    creator,
    msg_parms_string as error_message,
    is_active,
    cdc_operation as operation_type,
    inserted_at as analytics_timestamp,
    -- Calculated fields for Power BI
    CASE
        WHEN severity = 'ERROR' THEN 3
        WHEN severity = 'WARNING' THEN 2
        WHEN severity = 'INFO' THEN 1
        ELSE 0
    END as severity_level,
    DATE(created) as error_date_only,
    EXTRACT(HOUR FROM created) as error_hour,
    DATE(inserted_at) as analytics_date
FROM edi_error_analytics;

-- Grant permissions (if needed)
-- GRANT ALL ON edi_error_analytics TO postgres;
-- GRANT ALL ON vw_edi_error_summary TO postgres;

