# 🚀 YOUR CDC PIPELINE - SIMPLE EXPLANATION

## 📊 WHAT IS THIS PROJECT?

This is a **real-time data pipeline** that automatically copies data from SQL Server to PostgreSQL and displays it in Power BI.

```
SQL Server       →    Kafka     →    PostgreSQL    →    Power BI
(Source)              (Stream)        (Analytics)         (Dashboard)
```

---

## 🏗️ WHAT'S RUNNING WHERE?

### ✅ LOCAL WINDOWS (Your Computer)

1. **PostgreSQL 18** - Local database
   - Database name: `n4_analytics`
   - Stores analytics data
   - Service: `postgresql-x64-18`
   - **THIS IS WHERE YOUR DATA GOES!**

2. **SQL Server** - Source database
   - Database: `N4Universal`
   - Table: `edi_error`
   - **THIS IS WHERE YOU INSERT DATA!**

3. **Python Scripts**
   - Producer: Reads from SQL Server
   - Consumer: Writes to PostgreSQL

### ✅ DOCKER CONTAINERS

1. **Kafka** - Message broker (streaming platform)
2. **Zookeeper** - Kafka coordinator
3. **Kafka-UI** - Web interface (http://localhost:8080)

**Note:** There's also a Docker PostgreSQL container (`analytics_db`), but **YOU'RE NOT USING IT**. You're using your **local PostgreSQL** instead!

---

## 🔄 HOW IT WORKS (Step by Step)

### Step 1: SQL Server CDC Detects Changes
```
You insert data → SQL Server CDC captures it → Change recorded
```

### Step 2: Producer Reads Changes
```
Python Producer → Checks SQL Server every 5 seconds → Finds new records
```

### Step 3: Kafka Streams the Data
```
Producer → Publishes to Kafka topic "edi_error_events" → Message queued
```

### Step 4: Consumer Processes Messages
```
Python Consumer → Reads from Kafka → Writes to PostgreSQL (n4_analytics)
```

### Step 5: Power BI Shows the Data
```
Power BI → Queries PostgreSQL → Displays in dashboard
```

**Total Time:** 10-20 seconds from SQL Server insert to Power BI!

---

## 🎯 HOW TO RUN THE PROJECT

### STEP 1: Start Docker Services

```powershell
# Go to project folder
cd "C:\powerbi work"

# Start Kafka and related services
docker-compose up -d

# Verify they're running
docker ps
```

**You should see:**
- kafka
- zookeeper
- kafka-ui

### STEP 2: Start the Producer (Terminal 1)

```powershell
# Open PowerShell Terminal 1
cd "C:\powerbi work\producer"
python main.py
```

**You'll see:**
```
✓ Connected to SQL Server
✓ Producer started
Polling for changes every 5 seconds...
```

**Keep this running!**

### STEP 3: Start the Consumer (Terminal 2)

```powershell
# Open PowerShell Terminal 2
cd "C:\powerbi work\consumer"
python main_postgres.py
```

**You'll see:**
```
✓ PostgreSQL table created/verified
✓ Consumer started - Subscribed to: ['edi_error_events']
✓ Writing to PostgreSQL: localhost:5432/n4_analytics
Waiting for messages...
```

**Keep this running!**

### STEP 4: Connect Power BI

1. **Open Power BI Desktop**

2. **Get Data** → **PostgreSQL database**

3. **Enter connection details:**
   ```
   Server:   localhost
   Database: n4_analytics
   ```

4. **Credentials:**
   ```
   Username: postgres
   Password: root
   ```

5. **Select:** `vw_edi_error_summary`

6. **Click:** Load

---

## 🧪 HOW TO TEST THE FULL PIPELINE

### Method 1: Insert Data in SQL Server (SSMS)

1. **Open SQL Server Management Studio (SSMS)**

2. **Connect to your SQL Server**

3. **Run this SQL:**

```sql
USE N4Universal;
GO

-- Insert a test error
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
    999,                              -- Process key
    'TEST_PIPELINE_' + CONVERT(VARCHAR, GETDATE(), 108),  -- Unique key with timestamp
    'ERROR',                          -- Severity
    GETDATE(),                        -- Created time
    'PIPELINE_TEST',                  -- Creator
    'Testing full pipeline - inserted at ' + CONVERT(VARCHAR, GETDATE(), 120),
    1                                 -- Active
);
GO

-- Verify insert
SELECT TOP 1 * FROM edi_error ORDER BY gkey DESC;
GO
```

4. **Watch the magic happen!**

### Method 2: Quick Test Script

I'll create a PowerShell script that does everything for you:

```powershell
.\test-full-pipeline.ps1
```

---

## 👀 WATCHING THE DATA FLOW

### 1. Check Producer Terminal
You should see:
```
INFO - Found 1 changes from edi_error
INFO - Message delivered to edi_error_events [0] @offset 123
```

### 2. Check Consumer Terminal
You should see:
```
INFO - Received message from edi_error_events: gkey=999, operation=INSERT
INFO - ✓ Inserted record gkey=999 to PostgreSQL (operation=INSERT)
```

### 3. Check Kafka UI
- Open: http://localhost:8080
- Click: Topics → edi_error_events
- You'll see your message!

### 4. Check PostgreSQL
```powershell
python -c "import psycopg2; conn = psycopg2.connect(host='localhost', database='n4_analytics', user='postgres', password='root'); cursor = conn.cursor(); cursor.execute('SELECT COUNT(*) FROM edi_error_analytics;'); print(f'Total records: {cursor.fetchone()[0]}'); cursor.close(); conn.close()"
```

### 5. Check Power BI
- Click **Refresh** button
- Your new record should appear!

---

## 📊 CAN YOU SEE DYNAMIC UPDATES IN POWER BI?

### Option A: Manual Refresh (Simple)
- Click **Refresh** button in Power BI Desktop
- Data updates instantly from PostgreSQL
- **Best for testing**

### Option B: Auto-Refresh (Advanced)
Power BI Desktop **does NOT** auto-refresh automatically, but you can:

1. **Use DirectQuery Mode** (instead of Import)
   - When connecting, choose **DirectQuery**
   - Queries live data from PostgreSQL
   - Still need manual refresh clicks

2. **Publish to Power BI Service**
   - Publish your report online
   - Setup scheduled refresh (every hour, etc.)
   - Setup streaming datasets for real-time

3. **Use Page Refresh** (Power BI Desktop)
   - File → Options → Page refresh
   - Set interval: 10 seconds, 30 seconds, etc.
   - Automatically refreshes while you watch

**For Testing:** Just click **Refresh** manually each time!

---

## 🔥 COMPLETE TEST PROCEDURE

### 1. Start Everything
```powershell
# Terminal 1: Start Docker
cd "C:\powerbi work"
docker-compose up -d

# Terminal 2: Start Producer
cd "C:\powerbi work\producer"
python main.py

# Terminal 3: Start Consumer  
cd "C:\powerbi work\consumer"
python main_postgres.py
```

### 2. Insert Test Data
In SSMS, run:
```sql
USE N4Universal;
INSERT INTO edi_error (ediproc_gkey, msg_key, severity, created, creator, msg_parms_string, is_active)
VALUES (888, 'REAL_TIME_TEST', 'ERROR', GETDATE(), 'TEST', 'Testing real-time pipeline', 1);
```

### 3. Watch the Flow
- **Producer terminal:** Shows "Message delivered"
- **Consumer terminal:** Shows "Inserted record"
- **Wait 5-10 seconds**

### 4. Verify in PostgreSQL
```powershell
python -c "import psycopg2; conn = psycopg2.connect(host='localhost', database='n4_analytics', user='postgres', password='root'); cursor = conn.cursor(); cursor.execute('SELECT * FROM edi_error_analytics ORDER BY id DESC LIMIT 1;'); print(cursor.fetchone()); cursor.close(); conn.close()"
```

### 5. See in Power BI
- Open Power BI Desktop
- Click **Refresh**
- Your new record appears!

---

## 📈 WHAT YOU'LL SEE IN POWER BI

After inserting data, you'll see:

| id | gkey | error_code      | severity | error_date          |
|----|------|-----------------|----------|---------------------|
| 14 | 888  | REAL_TIME_TEST  | ERROR    | 2026-06-20 10:30:00 |
| 13 | 999  | TEST_PIPELINE   | ERROR    | 2026-06-20 10:25:00 |
| ... | ...  | ...            | ...      | ...                 |

**Each time you:**
1. Insert in SQL Server
2. Wait 10-20 seconds
3. Refresh Power BI
4. **New row appears!**

---

## ⚡ QUICK REFERENCE

### Connection Details

**SQL Server (Source):**
```
Server:   localhost
Database: N4Universal
Table:    edi_error
```

**PostgreSQL (Destination):**
```
Server:   localhost
Database: n4_analytics
User:     postgres
Password: root
Table:    edi_error_analytics
View:     vw_edi_error_summary
```

**Kafka UI:**
```
URL: http://localhost:8080
Topic: edi_error_events
```

**Power BI:**
```
Server:   localhost
Database: n4_analytics
User:     postgres
Password: root
Select:   vw_edi_error_summary
```

---

## 🛠️ TROUBLESHOOTING

### Producer not finding changes?
```powershell
# Check if CDC is enabled
sqlcmd -S localhost -U sa -P "YourStrong@Passw0rd" -Q "USE N4Universal; SELECT is_cdc_enabled FROM sys.databases WHERE name='N4Universal';"
```

### Consumer not receiving messages?
```powershell
# Check if Kafka is running
docker ps | findstr kafka

# Check Kafka UI
# Open: http://localhost:8080
```

### PostgreSQL connection failed?
```powershell
# Check service
Get-Service postgresql-x64-18

# Start if stopped
Start-Service postgresql-x64-18
```

### Power BI not showing new data?
1. Click **Refresh** button
2. Check PostgreSQL has the data
3. Make sure you selected `vw_edi_error_summary`

---

## 🎯 SUMMARY

**What runs WHERE:**
- **Docker:** Kafka, Zookeeper, Kafka-UI
- **Local:** PostgreSQL (n4_analytics), SQL Server, Python scripts

**How data flows:**
1. You insert in SQL Server
2. Producer reads it (every 5 sec)
3. Kafka streams it
4. Consumer writes to PostgreSQL
5. Power BI displays it (when you refresh)

**To test:**
1. Start Docker + Producer + Consumer
2. Insert data in SSMS
3. Wait 10-20 seconds
4. Refresh Power BI
5. See your new data!

**Is it real-time?**
- Near real-time (10-20 second delay)
- Power BI needs manual refresh (click button)
- Can setup auto-refresh in Power BI Service

---

## 📁 HELPFUL SCRIPTS

- `test-local-n4-analytics.ps1` - Verify setup
- `LOCAL_POSTGRES_POWERBI_GUIDE.md` - Detailed guide
- `insert-test-data-ssms.sql` - Sample insert queries

---

**YOU'RE READY!** Start the services and test your pipeline! 🚀

