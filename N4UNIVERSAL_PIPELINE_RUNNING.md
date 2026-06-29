# N4Universal Real-Time CDC Pipeline - RUNNING ✓

## 🎉 Setup Complete and Running!

### ✅ What's Running

**1. Kafka Infrastructure**
- Zookeeper: localhost:2181
- Kafka Broker: localhost:9092
- Kafka UI: http://localhost:8080

**2. Python Applications**
- **Producer** (PID: 29096): Polling SQL Server CDC every 5 seconds
  - Connected to: N4Universal database
  - Using:Windows Authentication
  - Tracking 6 EDI tables

- **Consumer** (PID: 33956): Listening to Kafka topics
  - Subscribed to 6 EDI event topics
  - Writing to: C:\powerbi work\pentaho\staging

**3. SQL Server CDC**
- Database: N4Universal (CDC ENABLED ✓)
- SQL Server Agent: RUNNING ✓
- CDC Capture Job: RUNNING ✓
- CDC Cleanup Job: RUNNING ✓

### 📋 Tables Being Tracked

All 6 EDI tables have Change Data Capture enabled:

1. **edi_error** → Topic: `edi_error_events`
2. **edi_batch** → Topic: `edi_batch_events`
3. **edi_interchange** → Topic: `edi_interchange_events`
4. **edi_transaction** → Topic: `edi_transaction_events`
5. **edi_session** → Topic: `edi_session_events`
6. **edi_trading_partners** → Topic: `edi_trading_partners_events`

### 🔄 Data Flow

```
N4Universal Database (EDI Tables)
         ↓
    SQL Server CDC
         ↓
  Python Producer
         ↓
    Kafka Topics
         ↓
  Python Consumer
         ↓
CSV Files (pentaho/staging/)
         ↓
  [Pentaho ETL - Optional]
         ↓
PostgreSQL Analytics DB
         ↓
    Power BI
```

## 📊 Testing the Pipeline

### Test 1: Insert a Record
Open SQL Server Management Studio or run:

```sql
-- Insert a test record into edi_error table
USE N4Universal;

INSERT INTO edi_error (col1, col2, col3, ...) -- Replace with actual columns
VALUES ('test_value1', 'test_value2', 'test_value3', ...);
```

**What happens:**
1. CDC captures the INSERT operation
2. Producer polls CDC and finds the change (~5 seconds)
3. Producer publishes JSON message to `edi_error_events` topic in Kafka
4. Consumer receives message from Kafka
5. Consumer writes to `pentaho/staging/edi_error_events.csv`

### Test 2: Update a Record
```sql
UPDATE edi_error 
SET col1 = 'updated_value' 
WHERE id = 123;  -- Replace with actual condition
```

CDC will capture this as an UPDATE operation (2 records: BEFORE and AFTER values).

### Test 3: Delete a Record
```sql
DELETE FROM edi_error 
WHERE id = 123;  -- Replace with actual condition
```

CDC captures the DELETE operation.

## 📈 Monitoring

### View Kafka Messages
1. Open: http://localhost:8080
2. Click on "Topics"
3. Look for: `edi_error_events`, `edi_batch_events`, etc.
4. Click on a topic → "Messages" to see events

### Check LSN Files
```powershell
# These files track the last processed Log Sequence Number
Get-ChildItem "C:\powerbi work\producer\*_lsn.txt"
```

Each file (e.g., `edi_error_lsn.txt`) contains a hexadecimal value representing the last CDC change processed.

### Check CSV Staging Files
```powershell
# Consumer writes Kafka messages here
Get-ChildItem "C:\powerbi work\pentaho\staging\*.csv"
```

### View Producer Logs
The producer prints to console. If you started it with `python -u main.py`, you'll see logs like:
```
2026-06-19 11:42:54 - INFO - Starting CDC Producer for N4Universal database...
2026-06-19 11:42:59 - INFO - Message delivered to edi_error_events [0]
```

### Check Python Processes
```powershell
Get-Process python | Format-Table Id, ProcessName, StartTime, @{Label="Memory(MB)";Expression={[math]::Round($_.WorkingSet64/1MB,2)}}
```

## 🔧 Management Commands

### Stop Everything
```powershell
# Stop Python processes
Stop-Process -Name python -Force

# Stop Kafka
cd "C:\powerbi work"
docker-compose down
```

### Restart Just the Producer
```powershell
# Stop all Python processes
Stop-Process -Name python -Force

# Start producer
cd "C:\powerbi work\producer"
python -u main.py
```

### Restart Just the Consumer
```powershell
# If producer is running, only stop consumer process manually
# Then start:
cd "C:\powerbi work\consumer"
python -u main.py
```

### View CDC Changes Directly in SQL
```sql
-- Get recent changes for edi_error table
USE N4Universal;

DECLARE @begin_lsn binary(10) = sys.fn_cdc_get_min_lsn('dbo_edi_error');
DECLARE @end_lsn binary(10) = sys.fn_cdc_get_max_lsn();

SELECT 
    __$operation AS Operation,  -- 1=DELETE, 2=INSERT, 3=UPDATE_BEFORE, 4=UPDATE_AFTER
    __$start_lsn AS LSN,
    *
FROM cdc.fn_cdc_get_all_changes_dbo_edi_error(@begin_lsn, @end_lsn, 'all')
ORDER BY __$start_lsn DESC;
```

## 🗄️ Next Steps (Optional)

### Setup PostgreSQL for Analytics

**If you have local PostgreSQL:**
```powershell
# Create analytics database
psql -U postgres -c "CREATE DATABASE n4_analytics;"

# Create tables (you'll need to design your analytics schema)
# Based on your EDI data structure
```

**Or use Docker:**
```powershell
docker-compose up -d postgres
```

### Setup Pentaho for ETL
Pentaho can read the CSV files from `pentaho/staging/` and load them into PostgreSQL with transformations.

**Alternative:** Modify the consumer to write directly to PostgreSQL instead of CSV files.

### Setup Power BI
1. Open Power BI Desktop
2. Get Data → PostgreSQL
3. Connect to your analytics database
4. Build dashboards from your EDI analytics tables

## 📞 Troubleshooting

### Producer not finding changes
- Check if CDC jobs are running: `EXEC sys.sp_cdc_help_jobs;`
- Verify SQL Server Agent is running
- Check if LSN files exist (means producer connected successfully)

### Consumer not creating CSV files
- Check Kafka UI - are messages in topics?
- Check consumer process is running
- Verify `pentaho/staging` directory exists

### No messages in Kafka
- Producer needs actual data changes to occur in N4Universal
- Insert test data into EDI tables
- Check producer logs for errors

### Memory Issues
Both processes consume memory. If running for long periods:
- Restart them periodically
- Monitor with: `Get-Process python`

## 📁 Project Files

- `producer/main.py` - CDC polling and Kafka publishing
- `consumer/main.py` - Kafka consuming and CSV writing
- `enable-cdc-n4universal.sql` - CDC setup script
- `check-status.ps1` - Quick status checker
- `SETUP_COMPLETE.md` - Original setup guide

## 🎯 Summary

Your real-time CDC pipeline is **ACTIVE and READY**!

It will automatically:
- Detect any INSERT, UPDATE, or DELETE in your 6 EDI tables
- Stream those changes through Kafka
- Stage them as CSV files for processing

The system is now waiting for data changes to occur in your N4Universal database EDI tables.

**To see it in action:** Simply modify data in any of your tracked EDI tables!

