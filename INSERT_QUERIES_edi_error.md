# INSERT QUERIES FOR edi_error TABLE

## ✓ Test Data Already Inserted!

**You already have 3 test records inserted (gkey: 248, 249, 250)**

Run this to see them:
```sql
USE N4Universal;
SELECT TOP 5 * FROM edi_error ORDER BY gkey DESC;
```

## 📝 Quick INSERT Query Templates

### Simple Insert (Minimum Required Fields)
```sql
USE N4Universal;

INSERT INTO edi_error (
    ediproc_gkey,  -- Required
    severity,       -- Required
    created,
    creator
)
VALUES (
    57042,         -- Use existing ediproc_gkey
    'ERROR',       -- ERROR, WARNING, or INFO
    GETDATE(),
    'YourUsername'
);
```

### Complete Insert (All Common Fields)
```sql
USE N4Universal;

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
    57042,                     -- ediproc_gkey
    NULL,                      -- editran_gkey (optional, can be NULL)
    'YOUR_ERROR_CODE',         -- msg_key - error identifier
    'Error parameters',         -- msg_parms
    'field_name',              -- msg_field
    'ERROR',                   -- severity: 'ERROR', 'WARNING', or 'INFO'
    GETDATE(),
    'CDC_USER',                -- creator
    GETDATE(),
    'CDC_USER',                -- changer
    'Detailed error message here',  -- msg_parms_string
    1,                         -- is_active: 1=active, 0=inactive
    'Alert description'        -- err_alert
);
```

### Multiple Records at Once
```sql
USE N4Universal;

-- Insert 5 test errors at once
INSERT INTO edi_error (ediproc_gkey, msg_key, severity, created, creator, is_active)
VALUES 
    (57042, 'DATA_VALIDATION_ERROR', 'ERROR', GETDATE(), 'System', 1),
    (57042, 'CONNECTION_TIMEOUT', 'WARNING', GETDATE(), 'System', 1),
    (57042, 'INVALID_FORMAT', 'ERROR', GETDATE(), 'System', 1),
    (57042, 'PROCESSING_COMPLETE', 'INFO', GETDATE(), 'System', 1),
    (57042, 'MISSING_REQUIRED_FIELD', 'ERROR', GETDATE(), 'System', 1);
```

### Real-World Example - EDI Partner Error
```sql
USE N4Universal;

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
    57042,
    'NO_EDI_TRADING_PARTNER_WITH_THIS_NAME',
    'Trading partner "XYZ_CORP" not found in the system. Please verify partner name.',
    'ERROR',
    GETDATE(),
    'EDI_PROCESSOR',
    1,
    'EDI Trading Partner Configuration Error'
);
```

### Real-World Example - Data Format Error
```sql
USE N4Universal;

INSERT INTO edi_error (
    ediproc_gkey,
    msg_key,
    msg_field,
    msg_parms_string,
    severity,
    created,
    creator,
    is_active
)
VALUES (
    57042,
    'INVALID_DATA_FORMAT',
    'container_number',
    'Container number must be 11 characters (4 letters + 7 digits). Received: "ABC123"',
    'ERROR',
    GETDATE(),
    'VALIDATION_ENGINE',
    1
);
```

## 🔄 Running the Test Script

Use the ready-made test script:
```powershell
sqlcmd -S localhost -E -i "C:\powerbi work\test-insert-edi-error.sql"
```

This inserts 3 test records and displays them.

## 📊 Viewing CDC Changes

After inserting, check if CDC captured the changes:

```sql
USE N4Universal;

-- View recent CDC changes for edi_error
DECLARE @begin_lsn binary(10) = sys.fn_cdc_get_min_lsn('dbo_edi_error');
DECLARE @end_lsn binary(10) = sys.fn_cdc_get_max_lsn();

SELECT 
    CASE __$operation
        WHEN 1 THEN 'DELETE'
        WHEN 2 THEN 'INSERT'
        WHEN 3 THEN 'UPDATE_BEFORE'
        WHEN 4 THEN 'UPDATE_AFTER'
    END AS Operation,
    gkey,
    ediproc_gkey,
    msg_key,
    severity,
    created
FROM cdc.fn_cdc_get_all_changes_dbo_edi_error(@begin_lsn, @end_lsn, 'all')
ORDER BY __$start_lsn DESC;
```

## ✅ Verification Steps

After inserting data:

1. **Wait 5-10 seconds** - Producer polls CDC every 5 seconds

2. **Check LSN file created**:
```powershell
Get-ChildItem "C:\powerbi work\producer\*edi_error*_lsn.txt"
```

3. **Check Kafka UI**: http://localhost:8080
   - Click "Topics"
   - Select "edi_error_events"
   - View messages

4. **Check CSV staging file**:
```powershell
Get-Content "C:\powerbi work\pentaho\staging\edi_error_events.csv"
```

## 🎯 Column Reference

| Column | Type | Required | Description |
|--------|------|----------|-------------|
| gkey | bigint | Auto | Primary key (auto-increment) |
| ediproc_gkey | bigint | ✓ | EDI process reference |
| editran_gkey | bigint | × | EDI transaction reference |
| msg_key | nvarchar(255) | × | Error code/identifier |
| msg_parms | nvarchar(max) | × | Error parameters |
| msg_field | nvarchar(255) | × | Field that caused error |
| severity | nvarchar(50) | ✓ | ERROR, WARNING, or INFO |
| created | datetime | × | Creation timestamp |
| creator | nvarchar(30) | × | User who created |
| changed | datetime | × | Last modified timestamp |
| changer | nvarchar(30) | × | User who modified |
| msg_parms_string | nvarchar(4000) | × | Detailed error message |
| is_active | bit | × | 1=active, 0=inactive |
| err_alert | nvarchar(255) | × | Alert description |

## 💡 Tips

- **gkey** is auto-increment - never specify it in INSERT
- **ediproc_gkey 57042** seems to be a valid value (from existing data)
- Use **severity** values: 'ERROR', 'WARNING', or 'INFO'
- **msg_key** should be a unique identifier for the error type
- **msg_parms_string** is great for detailed error descriptions

## 🚀 Quick Test

Copy and paste this to test immediately:
```sql
USE N4Universal;
INSERT INTO edi_error (ediproc_gkey, msg_key, severity, created, creator, is_active)
VALUES (57042, 'TEST_ERROR_' + CONVERT(VARCHAR, GETDATE(), 112), 'ERROR', GETDATE(), 'TEST_USER', 1);

-- View it
SELECT TOP 1 * FROM edi_error ORDER BY gkey DESC;
```

The CDC pipeline will detect this within 5-10 seconds and:
1. Producer reads it from CDC
2. Publishes to Kafka topic `edi_error_events`
3. Consumer writes to CSV file
4. Ready for Pentaho processing or Power BI analysis!

