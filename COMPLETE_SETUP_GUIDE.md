# COMPLETE SETUP SUMMARY: INSERT DATA & CONNECT POWER BI

## ✅ CURRENT STATUS

Your CDC pipeline is partially running:
- ✅ Docker containers: Running (Kafka, Zookeeper, Kafka-UI, PostgreSQL)
- ✅ PostgreSQL Database: `analytics_db` (container: postgres_analytics)
- ✅ Table created: edi_error_analytics
- ✅ View created: vw_edi_error_summary
- ⚠️ Consumer: Needs PostgreSQL connection fix

---

## 🔧 FIX POSTGRESQL CONNECTION

The consumer cannot connect to PostgreSQL due to a password issue. Here's how to fix it:

### Option 1: Recreate PostgreSQL Container (RECOMMENDED - Clean Start)

```powershell
# Stop and remove the current PostgreSQL container
docker stop postgres_analytics
docker rm postgres_analytics

# Recreate with proper password settings
docker run -d \
  --name postgres_analytics \
  -e POSTGRES_USER=analytics_user \
  -e POSTGRES_PASSWORD=analytics_pass \
  -e POSTGRES_DB=analytics_db \
  -p 5432:5432 \
  postgres:15

# Wait 10 seconds for it to start
Start-Sleep -Seconds 10

# Recreate the table and view
docker exec postgres_analytics psql -U analytics_user -d analytics_db <<'EOF'
CREATE TABLE IF NOT EXISTS edi_error_analytics (
    id SERIAL PRIMARY KEY,
    gkey BIGINT,
    ediproc_gkey BIGINT,
    editran_gkey BIGINT,
    msg_key VARCHAR(255),
    msg_parms TEXT,
    msg_field VARCHAR(255),
    severity VARCHAR(255),
    created TIMESTAMP,
    creator VARCHAR(30),
    changed TIMESTAMP,
    changer VARCHAR(30),
    msg_parms_string TEXT,
    is_active BOOLEAN,
    err_alert VARCHAR(255),
    cdc_operation VARCHAR(20),
    cdc_lsn VARCHAR(50),
    kafka_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    inserted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_edi_error_gkey ON edi_error_analytics(gkey);
CREATE INDEX IF NOT EXISTS idx_edi_error_severity ON edi_error_analytics(severity);
CREATE INDEX IF NOT EXISTS idx_edi_error_created ON edi_error_analytics(created);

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
EOF
```

### Option 2: Update Consumer Code

Edit `consumer\main_postgres.py` and change the connection config to:

```python
PG_CONFIG = {
    'host': '127.0.0.1',
    'port': 5432,
    'database': 'analytics_db',
    'user': 'analytics_user',
    'password': 'analytics_pass'  # Use the password from docker-compose.yml
}
```

---

## 🚀 START THE CONSUMER

After fixing PostgreSQL:

```powershell
# Terminal 1: Start Consumer
cd "C:\powerbi work\consumer"
python main_postgres.py
```

You should see:
```
INFO - PostgreSQL table edi_error_analytics created/verified successfully
INFO - ✓ Consumer started - Subscribed to: ['edi_error_events']
INFO - ✓ Writing directly to PostgreSQL: 127.0.0.1:5432/analytics_db
INFO - Waiting for messages...
```

---

## 📝 INSERT TEST DATA IN SSMS

1. **Open SQL Server Management Studio (SSMS)**
2. **Connect to your SQL Server** (localhost or your server)
3. **Open file**: `insert-test-data-ssms.sql`  
4. **Execute** (F5)

OR paste this directly:

```sql
USE N4Universal;
GO

INSERT INTO edi_error (
    ediproc_gkey, msg_key, severity, created, creator, 
    msg_parms_string, is_active
)
VALUES (
    12345,
    'TEST_POWER_BI_ERROR',
    'ERROR',
    GETDATE(),
    'POWER_BI_TEST',
    'This is a test error message for Power BI dashboard',
    1
);
GO

-- Verify insert
SELECT TOP 5 
    gkey, msg_key, severity, created 
FROM edi_error 
ORDER BY gkey DESC;
GO
```

---

## ✅ VERIFY DATA FLOW

### 1. Check SQL Server
```sql
SELECT TOP 5 * FROM edi_error ORDER BY gkey DESC;
```

### 2. Check Consumer Logs
Look for:
```
INFO - Received message from edi_error_events: gkey=XXXXX, operation=INSERT
INFO - ✓ Inserted record gkey=XXXXX to PostgreSQL (operation=INSERT)
```

### 3. Check PostgreSQL
```powershell
docker exec postgres_analytics psql -U analytics_user -d analytics_db -c "SELECT id, gkey, severity, msg_key, created FROM edi_error_analytics ORDER BY id DESC LIMIT 5;"
```

---

## 💼 CONNECT POWER BI

### Step 1: Open Power BI Desktop

### Step 2: Get Data from PostgreSQL

1. Click **Get Data** → **More...**
2. Search for **"PostgreSQL"**
3. Select **PostgreSQL database**
4. Click **Connect**

### Step 3: Enter Connection Details

```
Server: localhost
Database: analytics_db
```

Click **OK**

### Step 4: Authentication

- Select: **Database**
- Username: `analytics_user`
- Password: `analytics_pass`
- Click **Connect**

### Step 5: Select Data

Choose **ONE** of these options:

**Option A**: ✅ RECOMMENDED - Select `vw_edi_error_summary` (clean view with calculated fields)

**Option B**: Select `edi_error_analytics` (raw data)

Click **Load**

---

## 📊 CREATE POWER BI DASHBOARD

### Card Visuals (Top of dashboard)

1. **Total Errors**
   - Add visual: Card
   - Field: id (Count)
   
2. **Latest Update**
   - Add visual: Card  
   - Field: analytics_timestamp (Maximum)

### Pie Chart - Errors by Severity

- Visual: Pie Chart
- Legend: severity
- Values: id (Count)
- Colors:
  - ERROR = Red
  - WARNING = Orange
  - INFO = Blue

### Bar Chart - Top Error Codes

- Visual: Bar Chart
- Axis: error_code
- Values: id (Count)
- Sort: Descending by Count

### Line Chart - Errors Over Time

- Visual: Line Chart
- Axis: error_date (by Hour or Day)
- Values: id (Count)
- Legend: severity

### Table - Recent Errors

- Visual: Table
- Columns: error_date, error_code, severity, error_message
- Sort: error_date (Descending)

### Slicers

- Date Range (error_date)
- Severity
- Error Code

---

## 🔄 REFRESH DATA IN POWER BI

### Manual Refresh
Click the **Refresh** button in Power BI Desktop

### Auto-Refresh (Power BI Service)
1. Publish report to Power BI Service
2. Configure scheduled refresh (requires Gateway for on-premises data)
3. Set refresh schedule (e.g., every hour)

---

## 🧪 TEST THE COMPLETE PIPELINE

```powershell
# 1. Run verification
.\verify-pipeline-simple.ps1

# 2. Insert test data in SSMS
# (Run insert-test-data-ssms.sql)

# 3. Wait 5-10 seconds

# 4. Check PostgreSQL
docker exec postgres_analytics psql -U analytics_user -d analytics_db -c "SELECT COUNT(*) FROM edi_error_analytics;"

# 5. Refresh Power BI
# Click Refresh button
```

---

## 📞 CONNECTION STRING (Alternative)

If standard connection doesn't work, use Advanced with this connection string:

```
Server=localhost;Port=5432;Database=analytics_db;User Id=analytics_user;Password=analytics_pass;
```

---

## 🎯 DAX MEASURES FOR POWER BI

Add these measures for better analytics:

```dax
Total Errors = COUNT(vw_edi_error_summary[id])

Active Errors = 
CALCULATE(
    COUNT(vw_edi_error_summary[id]),
    vw_edi_error_summary[is_active] = TRUE
)

Critical Errors = 
CALCULATE(
    COUNT(vw_edi_error_summary[id]),
    vw_edi_error_summary[severity] = "ERROR"
)

Latest Update = MAX(vw_edi_error_summary[analytics_timestamp])
```

---

## 📁 FILES YOU HAVE

1. `insert-test-data-ssms.sql` - Insert test data in SQL Server
2. `verify-powerbi-data.sql` - Verify data in PostgreSQL  
3. `verify-pipeline-simple.ps1` - Check entire pipeline status
4. `powerbi-connection-guide.md` - Detailed Power BI guide
5. `QUICKSTART_POWERBI.md` - Quick reference
6. `restart-consumer.ps1` - Restart consumer script

---

## ✅ SUCCESS CHECKLIST

- [ ] PostgreSQL connection fixed
- [ ] Consumer running without errors
- [ ] Inserted test data in SQL Server
- [ ] Data visible in PostgreSQL
- [ ] Power BI connected to PostgreSQL
- [ ] Visualizations created
- [ ] Data refreshes successfully

---

**Need Help?**
- Check logs: `docker logs postgres_analytics`
- Verify containers: `docker ps`
- Test connection: `python test_connection.py`

**Data Flow Times:**
- SQL Server CDC detection: 2-5 seconds
- Kafka processing: 1-2 seconds
- Consumer to PostgreSQL: 1-2 seconds
- **Total latency: ~5-10 seconds**

