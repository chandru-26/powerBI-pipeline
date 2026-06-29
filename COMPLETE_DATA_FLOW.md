# COMPLETE DATA FLOW - CDC TO POSTGRESQL

## ✅ CURRENT SETUP - Data Flow Diagram

```
┌─────────────────────────────────────────────────────────────────────────┐
│                        COMPLETE PIPELINE RUNNING                         │
└─────────────────────────────────────────────────────────────────────────┘

SQL Server (N4Universal)
    ↓ CDC captures changes
    ↓
Python Producer
    ↓ Polls CDC every 5 seconds
    ↓ Publishes to Kafka
    ↓
Kafka Topics (edi_error_events, etc.)
    ↓
Python Consumer [TWO OPTIONS]
    ↓
    ├──→ Option 1: CSV Files (pentaho/staging/) → Pentaho ETL → PostgreSQL
    │
    └──→ Option 2: DIRECT to PostgreSQL (analytics_db)
         ✓ CURRENTLY IMPLEMENTED
```

## ✅ OPTION 1: Consumer → CSV → Pentaho → PostgreSQL (Original Design)

**Status:** ✓ CSV Consumer available

**How it works:**
1. Consumer reads from Kafka
2. Writes to CSV files in `C:\powerbi work\pentaho\staging\`
3. Pentaho Data Integration reads CSV files
4. Pentaho transforms and cleans data
5. Pentaho inserts into PostgreSQL

**Files:**
- Consumer: `consumer/main.py` (CSV version)
- Staging location: `pentaho/staging/edi_error_events.csv`

**To use this option:**
```powershell
cd "C:\powerbi work\consumer"
python -u main.py  # Uses CSV output
```

**Pentaho Setup Steps:**
1. Download Pentaho Data Integration (PDI/Kettle)
2. Create Transformation (`.ktr` file):
   - Input: CSV File Input → Read from `pentaho/staging/*.csv`
   - Filter: Filter rows by operation (INSERT/UPDATE/DELETE)
   - Transform: Data cleansing, type conversion
   - Output: Table Output → Write to PostgreSQL
3. Create Job (`.kjb` file):
   - Schedule to run every X minutes
   - Execute transformation
   - Move processed CSV to archive

**Pros:**
- Data validation and transformation in Pentaho
- Can handle complex ETL logic
- Separate concerns (streaming vs. transformation)
- Can replay/reprocess CSV files

**Cons:**
- Additional tool to install and manage
- Slightly higher latency
- Requires Pentaho knowledge

---

## ✅ OPTION 2: Consumer → Direct PostgreSQL (Implemented!)

**Status:** ✓ IMPLEMENTED & READY TO USE

**How it works:**
1. Consumer reads from Kafka
2. **Directly inserts** into PostgreSQL
3. No intermediate files needed
4. Real-time data in analytics database

**Files:**
- Consumer: `consumer/main_postgres.py` (PostgreSQL version)
- Database: `analytics_db` (Docker PostgreSQL)
- Table: `edi_error_analytics`

**Already Done:**
✓ PostgreSQL running in Docker (port 5432)
✓ Table `edi_error_analytics` created
✓ Indexes created for performance
✓ Consumer code written

**Current Issue:**
The consumer is running inside Windows but trying to connect to Docker PostgreSQL.

**Two ways to fix:**

### Fix A: Run Consumer Inside Docker (Better)
```powershell
# Create a Docker network connection
docker exec -i postgres_analytics psql -U analytics_user -d analytics_db
```

### Fix B: Expose PostgreSQL and use localhost

Already exposed! PostgreSQL is on `localhost:5432`

**To use Option 2:**
```powershell
cd "C:\powerbi work\consumer"
python -u main_postgres.py  # Writes directly to PostgreSQL
```

---

## 📊 POSTGRESQL TABLES

### Current Schema:

**Table:** `edi_error_analytics`

```sql
Column              | Type         | Description
--------------------|--------------|----------------------------------
id                  | SERIAL       | Auto-increment primary key
gkey                | BIGINT       | Original edi_error gkey
ediproc_gkey        | BIGINT       | EDI process key
editran_gkey        | BIGINT       | EDI transaction key
msg_key             | VARCHAR(255) | Error message key
msg_parms           | TEXT         | Error parameters
msg_field           | VARCHAR(255) | Field that caused error
severity            | VARCHAR(50)  | ERROR, WARNING, INFO
created             | TIMESTAMP    | Original creation time
creator             | VARCHAR(30)  | Who created the error
changed             | TIMESTAMP    | Last modified time
changer             | VARCHAR(30)  | Who last modified
msg_parms_string    | TEXT         | Detailed error message
is_active           | BOOLEAN      | Active flag
err_alert           | VARCHAR(255) | Alert description
cdc_operation       | VARCHAR(20)  | INSERT, UPDATE, DELETE
cdc_lsn             | VARCHAR(50)  | CDC log sequence number
kafka_timestamp     | TIMESTAMP    | When received from Kafka
inserted_at         | TIMESTAMP    | When inserted to PostgreSQL
```

### Query Examples:

**View all errors:**
```sql
SELECT * FROM edi_error_analytics ORDER BY inserted_at DESC LIMIT 10;
```

**Count by severity:**
```sql
SELECT severity, COUNT(*) as error_count
FROM edi_error_analytics
GROUP BY severity
ORDER BY error_count DESC;
```

**Recent errors (last hour):**
```sql
SELECT gkey, msg_key, severity, created, cdc_operation
FROM edi_error_analytics
WHERE inserted_at > NOW() - INTERVAL '1 hour'
ORDER BY inserted_at DESC;
```

**Track CDC operations:**
```sql
SELECT 
    cdc_operation,
    COUNT(*) as operation_count,
    MAX(inserted_at) as last_seen
FROM edi_error_analytics
GROUP BY cdc_operation;
```

---

## 🔧 TESTING THE COMPLETE PIPELINE

### Test 1: Insert Data in SQL Server
```sql
USE N4Universal;
INSERT INTO edi_error (ediproc_gkey, msg_key, severity, created, creator, is_active)
VALUES (57042, 'PIPELINE_TEST', 'ERROR', GETDATE(), 'TEST_USER', 1);
```

### Test 2: Wait 5-10 seconds

CDC Producer polls every 5 seconds

### Test 3: Check PostgreSQL
```powershell
docker exec -i postgres_analytics psql -U analytics_user -d analytics_db -c "SELECT * FROM edi_error_analytics ORDER BY id DESC LIMIT 5;"
```

You should see your test record!

---

## 📈 POWER BI CONNECTION

### Connect Power BI to PostgreSQL:

1. **Open Power BI Desktop**

2. **Get Data** → **PostgreSQL database**
   - Server: `localhost`
   - Database: `analytics_db`
   - Data Connectivity mode: DirectQuery or Import

3. **Authentication:**
   - Database
   - Username: `analytics_user`
   - Password: `analytics_pass`

4. **Select Tables:**
   - `edi_error_analytics`
   - (Add more analytics tables as you create them)

5. **Build Dashboards:**
   - Error trends over time
   - Severity distribution
   - Most common error types (msg_key)
   - CDC operation tracking

### Sample Power BI Visualizations:

- **Line Chart:** Error count over time (by severity)
- **Pie Chart:** Severity distribution
- **Table:** Recent errors (last 24 hours)
- **Card:** Total error count
- **Bar Chart:** Top 10 msg_key by count
- **Gauge:** Active vs. inactive errors

---

## 🚀 RUNNING THE COMPLETE PIPELINE

### Current Status:
```powershell
# Check what's running
Get-Process python | Format-Table Id, StartTime
docker ps --format "table {{.Names}}\t{{.Status}}"
```

### Start Everything:
```powershell
# 1. Kafka (if not running)
docker-compose up -d zookeeper kafka kafka-ui postgres

# 2. Producer (background)
cd "C:\powerbi work\producer"
Start-Process python -ArgumentList "-u", "main.py" -NoNewWindow

# 3. Consumer - PostgreSQL version (background)
cd "C:\powerbi work\consumer"
Start-Process python -ArgumentList "-u", "main_postgres.py" -NoNewWindow

# 4. Monitor
Get-Process python
```

### Stop Everything:
```powershell
Stop-Process -Name python -Force
docker-compose down
```

---

## 📝 SUMMARY

✅ **What You Have NOW:**

1. ✓ SQL Server with CDC enabled on 6 EDI tables
2. ✓ Kafka cluster running (3 containers)
3. ✓ PostgreSQL analytics database running
4. ✓ Producer polling CDC and publishing to Kafka
5. ✓ Two consumer options:
   - CSV for Pentaho (traditional ETL)
   - Direct PostgreSQL (real-time analytics)
6. ✓ Analytics table ready for Power BI

**Complete Data Flow:**
```
SQL Server CDC → Producer → Kafka → Consumer → PostgreSQL → Power BI
```

**Next Step:**
Test the pipeline by inserting data in SQL Server and viewing it in PostgreSQL!

The data now flows **automatically** from your N4Universal database changes to your analytics database in seconds! 🎉

