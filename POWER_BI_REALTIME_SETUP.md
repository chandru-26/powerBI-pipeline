# Power BI Real-Time Dashboard Setup Guide

## 🎯 Objective
Create a Power BI card that shows the **dynamic count of EDI errors** updating in real-time

---

## ✅ Prerequisites (Already Complete!)

- ✓ SQL Server with CDC enabled on `edi_error` table
- ✓ Producer running (captures CDC changes → sends to Kafka)
- ✓ Consumer running (reads from Kafka → writes to PostgreSQL)
- ✓ PostgreSQL database: `n4_analytics`
- ✓ Table: `edi_error_analytics` with indexed data

---

## 📊 Power BI Setup Steps

### Step 1: Connect to PostgreSQL (DirectQuery Mode)

1. **Open Power BI Desktop**

2. **Get Data → PostgreSQL database**
   - Server: `localhost:5432`
   - Database: `n4_analytics`
   - Data Connectivity mode: **DirectQuery** ⚠️ (NOT Import!)

3. **Credentials:**
   - Username: `postgres`
   - Password: `root`

4. **Select Table:** `edi_error_analytics`

---

### Step 2: Create Real-Time Error Count Card

1. **Add a Card Visual**
   - From Visualizations pane, click "Card"

2. **Add Measure:**
   - Click on `edi_error_analytics` table
   - Right-click → New Measure
   - Name: `Total Errors`
   - Formula:
   ```DAX
   Total Errors = COUNT(edi_error_analytics[id])
   ```

3. **Drag to Card:**
   - Drag `Total Errors` measure to the card visual

4. **Format the Card:**
   - Click on Format visual (paint roller icon)
   - Category label: "EDI Errors"
   - Data label: Large font, red color
   - Background: Light gray or gradient

---

### Step 3: Enable Auto-Refresh

1. **File → Options and settings → Options**

2. **CURRENT FILE → Report settings**
   - Enable: "DirectQuery - Allow unrestricted refresh frequency"

3. **Click on blank canvas (no visual selected)**

4. **Format → Page refresh**
   - Enable: "Auto page refresh"
   - Refresh type: "Auto page refresh"
   - Refresh every: **5 seconds** (or 10 seconds for production)

---

### Step 4: Additional Visuals (Optional)

#### Error Severity Breakdown (Pie Chart)
```DAX
Error by Severity = 
SUMMARIZE(
    edi_error_analytics,
    edi_error_analytics[severity],
    "Count", COUNT(edi_error_analytics[id])
)
```

#### Errors Over Time (Line Chart)
- X-axis: `inserted_at` (by hour/minute)
- Y-axis: Count of errors
- Refresh: Every 5-10 seconds

#### Latest Errors Table
- Columns: `msg_key`, `severity`, `inserted_at`
- Filter: TOP 10 by `inserted_at` DESC
- Shows most recent errors

---

## 🧪 Testing the Real-Time Flow

### Test 1: Insert New Errors
```powershell
# Run this in PowerShell to insert test data
sqlcmd -S localhost -E -d N4Universal -Q @"
INSERT INTO dbo.edi_error (ediproc_gkey, editran_gkey, msg_key, severity, created, creator)
VALUES 
(7001, 8001, 'TEST_POWERBI_001', 'CRITICAL', GETDATE(), 'POWERBI_TEST'),
(7002, 8002, 'TEST_POWERBI_002', 'HIGH', GETDATE(), 'POWERBI_TEST'),
(7003, 8003, 'TEST_POWERBI_003', 'MEDIUM', GETDATE(), 'POWERBI_TEST');

SELECT 'Inserted 3 test errors' AS Status;
"@
```

### Test 2: Watch the Flow
1. **SQL Server** → Error inserted (above command)
2. **Producer** → Captures CDC change within 5 seconds
3. **Kafka** → Message sent to `edi_error_events` topic
4. **Consumer** → Reads from Kafka, writes to PostgreSQL
5. **Power BI** → Refreshes every 5-10 seconds → Card count increases! 🎉

### Test 3: Verify Pipeline
```powershell
# Check count in PostgreSQL
$env:PGPASSWORD='root'
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -h localhost -d n4_analytics -c `
"SELECT COUNT(*) FROM edi_error_analytics;"

# Check latest records
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -h localhost -d n4_analytics -c `
"SELECT msg_key, severity, inserted_at FROM edi_error_analytics ORDER BY inserted_at DESC LIMIT 5;"
```

---

## 🔄 Data Flow Diagram

```
SQL Server (N4Universal)
   ↓ CDC captures changes
Producer (Python)
   ↓ Sends to Kafka topic: edi_error_events
Kafka Broker
   ↓ Consumed by
Consumer (Python)
   ↓ Inserts into
PostgreSQL (n4_analytics.edi_error_analytics)
   ↓ DirectQuery every 5-10 seconds
Power BI Dashboard
   📊 CARD UPDATES AUTOMATICALLY! ✨
```

---

## 📈 Advanced Power BI Features

### 1. Error Trend Analysis
```DAX
Errors Today = 
CALCULATE(
    COUNT(edi_error_analytics[id]),
    edi_error_analytics[inserted_at] >= TODAY()
)

Errors This Hour = 
CALCULATE(
    COUNT(edi_error_analytics[id]),
    edi_error_analytics[inserted_at] >= NOW() - TIME(1,0,0)
)
```

### 2. Conditional Formatting
- If `Total Errors` > 1000 → Red background
- If `Total Errors` > 500 → Yellow background
- Else → Green background

### 3. Alerts (Power BI Service)
- Publish to Power BI Service
- Set alert: Notify if `Total Errors` > threshold
- Email notification to admins

---

## 🛠️ Troubleshooting

### Power BI Not Updating?
1. Check DirectQuery mode (not Import)
2. Verify auto-refresh enabled
3. Check PostgreSQL connection
4. Verify consumer is running: `Get-Process python`

### No Data Showing?
```powershell
# Check if consumer is running
Get-Process python

# Check PostgreSQL has data
$env:PGPASSWORD='root'
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -h localhost -d n4_analytics -c `
"SELECT COUNT(*) FROM edi_error_analytics;"
```

### Slow Performance?
- Increase refresh interval to 30 seconds
- Add indexes to PostgreSQL table (already done in setup)
- Use summary tables for aggregations

---

## 🚀 Production Deployment

### Performance Optimization
```sql
-- PostgreSQL indexes (already created)
CREATE INDEX idx_edi_error_gkey ON edi_error_analytics(gkey);
CREATE INDEX idx_edi_error_severity ON edi_error_analytics(severity);
CREATE INDEX idx_edi_error_inserted ON edi_error_analytics(inserted_at);
```

### Monitoring
- Monitor producer logs for CDC capture latency
- Monitor Kafka lag for consumer group
- Monitor PostgreSQL query performance

### Scaling
- Add more consumer instances for parallel processing
- Use PostgreSQL connection pooling
- Use Power BI Premium for higher refresh rates

---

## 📝 Quick Reference

| Component | Endpoint | Status Check |
|-----------|----------|--------------|
| SQL Server | localhost | `sqlcmd -S localhost -E -Q "SELECT @@VERSION"` |
| Kafka UI | http://localhost:8080 | Web browser |
| Kafka Broker | localhost:9092 | Check Kafka UI |
| PostgreSQL | localhost:5432 | `docker ps \| grep postgres` |
| Producer | Running in background | `Get-Process python` |
| Consumer | Running in background | `Get-Process python` |

---

## 🎓 Next Steps

1. ✅ Set up DirectQuery connection in Power BI
2. ✅ Create error count card
3. ✅ Enable auto-refresh (5-10 seconds)
4. 🧪 Insert test data and watch it update!
5. 📊 Add more visuals (severity breakdown, trends)
6. 🔔 Set up alerts in Power BI Service
7. 🚀 Deploy to production

---

**🎉 You now have a complete real-time analytics pipeline!**

Every error inserted into SQL Server will automatically flow through CDC → Kafka → PostgreSQL → Power BI within seconds!

