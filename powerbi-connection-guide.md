# Power BI Connection Guide

## Connect Power BI to PostgreSQL Database

### Step 1: Install PostgreSQL Connector (if not already installed)
1. Open Power BI Desktop
2. Go to **File → Options and settings → Options**
3. Under **Security**, ensure you can use PostgreSQL connector

### Step 2: Get Data from PostgreSQL

1. **Open Power BI Desktop**

2. **Click "Get Data"**
   - Home tab → Get Data → More...
   - Search for "PostgreSQL"
   - Select **PostgreSQL database**
   - Click **Connect**

3. **Enter Connection Details:**
   ```
   Server: localhost
   Database: n4_analytics
   ```
   - Click **OK**

4. **Authentication:**
   - Select **Database** authentication
   - Username: `postgres`
   - Password: `postgres` (or your password from docker-compose.yml)
   - Click **Connect**

### Step 3: Select Tables/Views

You have two options:

#### Option A: Use the Simplified View (Recommended)
- Select: `vw_edi_error_summary`
- This view has clean column names and calculated fields ready for Power BI

#### Option B: Use the Main Table
- Select: `edi_error_analytics`
- This has all raw data if you need more detail

Click **Load** or **Transform Data** (if you want to make changes)

### Step 4: Create Your Visualizations

#### Suggested Visuals:

1. **Card Visuals** (Top of dashboard)
   - Total Errors
   - Active Errors
   - Last Update Time

2. **Pie Chart** - Errors by Severity
   - Values: `id` (Count)
   - Legend: `severity`
   - Colors: 
     - ERROR = Red
     - WARNING = Orange
     - INFO = Blue

3. **Bar Chart** - Top Error Codes
   - Axis: `error_code`
   - Values: `id` (Count)
   - Sort by: Count (Descending)

4. **Line Chart** - Errors Over Time
   - Axis: `error_date` (by day/hour)
   - Values: `id` (Count)
   - Legend: `severity`

5. **Table** - Recent Errors
   - Columns: `error_date`, `error_code`, `severity`, `error_message`
   - Filter: Last 24 hours
   - Sort: `error_date` (Descending)

6. **Slicers**
   - Date Range
   - Severity
   - Error Code

### Step 5: Setup Auto-Refresh

1. **For Power BI Desktop:**
   - Each time you open the report, click **Refresh**
   - Data is pulled fresh from PostgreSQL

2. **For Power BI Service (Online):**
   - Publish your report
   - Setup a **Gateway** for on-premises PostgreSQL
   - Configure scheduled refresh (hourly recommended)

### Step 6: Test the Pipeline

1. **Run the insert script in SSMS:**
   ```sql
   -- File: insert-test-data-ssms.sql
   USE N4Universal;
   GO
   
   INSERT INTO edi_error (...) VALUES (...);
   ```

2. **Wait 5-10 seconds** for CDC pipeline to process

3. **Verify in PostgreSQL:**
   ```sql
   SELECT * FROM vw_edi_error_summary ORDER BY id DESC LIMIT 5;
   ```

4. **Refresh Power BI:**
   - Click **Refresh** button in Power BI Desktop
   - Your new records should appear!

---

## Sample DAX Measures

Add these measures for better analytics:

### Total Errors
```dax
Total Errors = COUNT(vw_edi_error_summary[id])
```

### Active Errors Only
```dax
Active Errors = 
CALCULATE(
    COUNT(vw_edi_error_summary[id]),
    vw_edi_error_summary[is_active] = TRUE
)
```

### Critical Error Count
```dax
Critical Errors = 
CALCULATE(
    COUNT(vw_edi_error_summary[id]),
    vw_edi_error_summary[severity] = "ERROR"
)
```

### Error Rate (Last Hour vs Previous Hour)
```dax
Error Rate Change = 
VAR LastHour = 
    CALCULATE(
        COUNT(vw_edi_error_summary[id]),
        vw_edi_error_summary[error_hour] = HOUR(NOW())
    )
VAR PrevHour = 
    CALCULATE(
        COUNT(vw_edi_error_summary[id]),
        vw_edi_error_summary[error_hour] = HOUR(NOW()) - 1
    )
RETURN
    DIVIDE(LastHour - PrevHour, PrevHour, 0)
```

### Latest Data Timestamp
```dax
Latest Update = MAX(vw_edi_error_summary[analytics_timestamp])
```

---

## Connection String (Alternative Method)

If you prefer to use advanced options:

```
Server=localhost;Port=5432;Database=n4_analytics;User Id=postgres;Password=postgres;
```

---

## Troubleshooting

### Issue: Cannot connect to PostgreSQL
**Solution:**
1. Verify Docker container is running: `docker ps`
2. Check if PostgreSQL is accessible: `docker exec -it postgres_analytics psql -U analytics_user -d analytics_db`

### Issue: No data showing
**Solution:**
1. Run verification script: `verify-powerbi-data.sql`
2. Check if consumer is running: `cd C:\powerbi work\consumer; python main_postgres.py`
3. Verify Kafka has messages in topic `edi_error_events`

### Issue: Data not updating
**Solution:**
1. Click **Refresh** in Power BI
2. Check last `inserted_at` timestamp in PostgreSQL
3. Verify producer and consumer are running

### Issue: Performance is slow
**Solution:**
1. Use the view `vw_edi_error_summary` instead of main table
2. Add date filters (last 7 days, 30 days)
3. Create aggregated tables for historical data

---

## Quick Verification PowerShell Script

```powershell
# Run this to verify the complete pipeline
cd "C:\powerbi work"
.\check-status.ps1
```

This will show:
- Docker containers status
- Producer/Consumer processes
- Latest PostgreSQL records
- Kafka topics

---

## Next Steps

1. ✅ Insert test data using `insert-test-data-ssms.sql`
2. ✅ Verify data in PostgreSQL using `verify-powerbi-data.sql`
3. ✅ Connect Power BI to PostgreSQL
4. ✅ Create visualizations
5. ✅ Setup auto-refresh
6. ✅ Share dashboard with team

---

**Data Flow:**
```
SQL Server (edi_error table)
    ↓ CDC captures changes
Kafka Producer
    ↓ Publishes to topic: edi_error_events
Kafka Broker
    ↓ Streams messages
Consumer (Python)
    ↓ Processes and inserts
PostgreSQL (edi_error_analytics table)
    ↓ Query via ODBC/PostgreSQL connector
Power BI Desktop/Service
```

Enjoy your real-time EDI error analytics dashboard! 🎉


