# 🚀 Quick Start: Insert Data from SSMS and Verify in Power BI

## Files Created for You

1. **insert-test-data-ssms.sql** - Run this in SSMS to insert test data
2. **verify-powerbi-data.sql** - Run this in PostgreSQL to verify data
3. **verify-pipeline-to-powerbi.ps1** - PowerShell script to check entire pipeline
4. **powerbi-connection-guide.md** - Complete guide for Power BI connection and setup

---

## ⚡ Quick Steps (5 Minutes)

### Step 1: Insert Data in SSMS
```sql
-- Open SSMS and connect to your SQL Server
-- File → Open → insert-test-data-ssms.sql
-- Press F5 to execute

-- Or copy this quick insert:
USE N4Universal;
GO

INSERT INTO edi_error (
    ediproc_gkey, msg_key, severity, created, creator, 
    msg_parms_string, is_active
)
VALUES (
    12345,
    'TEST_ERROR',
    'ERROR',
    GETDATE(),
    'TEST_USER',
    'This is a test error for Power BI',
    1
);
GO

SELECT TOP 5 * FROM edi_error ORDER BY gkey DESC;
GO
```

### Step 2: Verify Pipeline (PowerShell)
```powershell
# Open PowerShell in: C:\powerbi work\
.\verify-pipeline-to-powerbi.ps1
```

This will check:
- ✓ Docker containers running
- ✓ Data in SQL Server
- ✓ Kafka topics
- ✓ Data in PostgreSQL
- ✓ Producer/Consumer status

### Step 3: Open Power BI

1. **Launch Power BI Desktop**

2. **Get Data** → PostgreSQL Database
   - Server: `localhost`
   - Database: `n4_analytics`

3. **Credentials:**
   - Username: `postgres`
   - Password: `postgres`

4. **Select:** `vw_edi_error_summary` (this is the clean view)

5. **Click Load**

### Step 4: Create Simple Dashboard

**Add these visuals:**

1. **Card** - Total Errors
   - Field: `id` (Count)

2. **Pie Chart** - By Severity
   - Legend: `severity`
   - Values: `id` (Count)

3. **Table** - Recent Errors
   - Columns: `error_date`, `error_code`, `severity`, `error_message`

4. **Line Chart** - Errors Over Time
   - Axis: `error_date`
   - Values: `id` (Count)

---

## 🔄 Data Flow

```
┌─────────────────┐
│   SQL Server    │
│  (N4Universal)  │
│   edi_error     │
└────────┬────────┘
         │ CDC captures changes
         ↓
┌─────────────────┐
│ Kafka Producer  │
│   (Python)      │
└────────┬────────┘
         │ Publishes to topic
         ↓
┌─────────────────┐
│ Kafka Broker    │
│ edi_error_events│
└────────┬────────┘
         │ Streams messages
         ↓
┌─────────────────┐
│ Kafka Consumer  │
│   (Python)      │
└────────┬────────┘
         │ Inserts data
         ↓
┌─────────────────┐
│  PostgreSQL     │
│ (n4_analytics)  │
│ edi_error_      │
│  analytics      │
└────────┬────────┘
         │ Query via connector
         ↓
┌─────────────────┐
│   Power BI      │
│   Dashboard     │
└─────────────────┘
```

---

## ✅ Verification Checklist

- [ ] Docker containers running (`docker ps`)
- [ ] CDC enabled on edi_error table
- [ ] Producer running (check logs)
- [ ] Consumer running (check logs)
- [ ] Data in SQL Server (`SELECT * FROM edi_error`)
- [ ] Data in PostgreSQL (`SELECT * FROM edi_error_analytics`)
- [ ] Power BI connected to PostgreSQL
- [ ] Visuals showing data

---

## 🐛 Troubleshooting

### No data in PostgreSQL?

```powershell
# 1. Check if containers are running
docker ps

# 2. Check PostgreSQL directly
docker exec -it postgres_local psql -U postgres -d n4_analytics

# 3. Inside PostgreSQL, run:
SELECT COUNT(*) FROM edi_error_analytics;
SELECT * FROM edi_error_analytics ORDER BY id DESC LIMIT 5;
```

### Producer/Consumer not running?

```powershell
# Start Producer (Terminal 1)
cd "C:\powerbi work\producer"
python main.py

# Start Consumer (Terminal 2)
cd "C:\powerbi work\consumer"
python main_postgres.py
```

### Power BI not connecting?

1. Check PostgreSQL port: `docker port postgres_local`
2. Verify credentials: postgres/postgres
3. Try connection string:
   ```
   Server=localhost;Port=5432;Database=n4_analytics
   ```

---

## 📊 Sample Power BI Queries

### Get Last 24 Hours Only
```
= Table.SelectRows(
    vw_edi_error_summary, 
    each [error_date] >= DateTime.LocalNow() - #duration(1,0,0,0)
)
```

### Filter Active Errors Only
```
= Table.SelectRows(
    vw_edi_error_summary, 
    each [is_active] = true
)
```

---

## 📁 Files Reference

| File | Purpose | Where to Run |
|------|---------|--------------|
| `insert-test-data-ssms.sql` | Insert test data | SSMS (SQL Server) |
| `verify-powerbi-data.sql` | Verify data | pgAdmin (PostgreSQL) |
| `verify-pipeline-to-powerbi.ps1` | Check entire pipeline | PowerShell |
| `powerbi-connection-guide.md` | Detailed Power BI guide | Read in editor |

---

## 🎯 Expected Timeline

| Action | Time |
|--------|------|
| Insert data in SSMS | 10 seconds |
| CDC detects change | 2-5 seconds |
| Producer publishes to Kafka | 1-2 seconds |
| Consumer writes to PostgreSQL | 1-2 seconds |
| **Total latency** | **5-10 seconds** |
| Power BI refresh | On-demand (click Refresh) |

---

## 💡 Tips

1. **Keep terminals open** for Producer and Consumer to see real-time logs
2. **Check Kafka UI** at http://localhost:8080 to see messages
3. **Use the view** `vw_edi_error_summary` in Power BI (cleaner columns)
4. **Set up slicers** in Power BI for Date, Severity, Error Code
5. **Enable auto-refresh** in Power BI Service (after publishing)

---

## 📞 Quick Commands

```powershell
# Check everything is running
.\verify-pipeline-to-powerbi.ps1

# Insert test data (after opening SSMS)
# Run: insert-test-data-ssms.sql

# Check PostgreSQL
docker exec -it postgres_analytics psql -U analytics_user -d analytics_db -c "SELECT COUNT(*) FROM edi_error_analytics;"

# View Kafka UI
start http://localhost:8080
```

---

**Happy analyzing! 📊✨**

If you need help, check `powerbi-connection-guide.md` for detailed instructions.


