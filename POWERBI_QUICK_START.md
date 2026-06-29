# 🎯 HOW TO SEE DYNAMIC ERROR COUNT IN POWER BI

## Quick Start (5 Minutes)

### ✅ System is Running
- Producer: ✓ Monitoring SQL Server CDC
- Consumer: ✓ Writing to PostgreSQL  
- PostgreSQL: ✓ Database `n4_analytics` ready
- Table: ✓ `edi_error_analytics` with data

---

## Power BI Setup - Step by Step

### 1. Open Power BI Desktop

### 2. Connect to Data Source
- Click **Get Data** → **PostgreSQL database**
- Server: `localhost:5432`
- Database: `n4_analytics`
- **IMPORTANT**: Select **DirectQuery** (NOT Import!)
- Click **OK**

### 3. Enter Credentials
- Username: `postgres`
- Password: `root`
- Click **Connect**

### 4. Select Table
- Check: `edi_error_analytics`
- Click **Load**

### 5. Create Error Count Card
- From **Visualizations** pane, click **Card** icon
- Drag `id` column to the card
- Power BI will automatically show count
-  OR create measure:
  ```DAX
  Total Errors = COUNT(edi_error_analytics[id])
  ```

### 6. Enable Auto-Refresh
1. Click on blank canvas (no visual selected)
2. Go to **Format** tab → **Page information** → **Page refresh**
3. Toggle **ON**: Auto page refresh
4. Set interval: **10 seconds**

### 7. Test It!
1. Open PowerShell
2. Run: `& "C:\powerbi work\test-pipeline.ps1"`
3. Watch your Power BI card update after ~10-15 seconds!

---

## 🧪 Testing the Dynamic Flow

### Quick Test (PowerShell)
```powershell
# Insert new error
sqlcmd -S localhost -E -d N4Universal -Q "INSERT INTO dbo.edi_error (ediproc_gkey, editran_gkey, msg_key, severity, created, creator) VALUES (9001, 8001, 'POWERBI_TEST', 'HIGH', GETDATE(), 'TEST');"

# Wait 10-15 seconds
# Watch Power BI card increase by 1!
```

### Automated Test
```powershell
# Run the test script
& "C:\powerbi work\test-pipeline.ps1"

# This will:
# 1. Show current count
# 2. Insert 3 new errors
# 3. Wait for pipeline
# 4. Show new count
# 5. Verify the increase
```

---

## 📊 Data Flow Timeline

```
INSERT into SQL Server (0 seconds)
         ↓
CDC Capture (0-5 seconds) 
         ↓
Kafka Message (~instant)
         ↓ 
Consumer Writes to PostgreSQL (~instant)
         ↓
Power BI Refreshes (next refresh cycle, 10 seconds)
         ↓
CARD UPDATES! ✨
```

**Total Time**: ~10-20 seconds from INSERT to Power BI update

---

## 🎨 Advanced Visualizations

### Severity Breakdown (Pie Chart)
1. Add **Pie Chart** visual
2. Legend: `severity`
3. Values: `id` (count)

### Errors by Hour (Line Chart)
1. Add **Line Chart** visual
2. X-axis: `inserted_at` (Hour)
3. Y-axis: `id` (count)

### Latest Errors Table
1. Add **Table** visual
2. Columns: `msg_key`, `severity`, `inserted_at`
3. Sort by: `inserted_at` descending

---

## 🔧 Troubleshooting

### Power BI Not Updating?

**Check 1: DirectQuery Mode**
```
Look at bottom right of Power BI
Should say "DirectQuery" not "Import"
```

**Check 2: Auto-Refresh Enabled**
```
Format → Page refresh → Auto page refresh = ON
```

**Check 3: Producer Running**
```powershell
Get-Process python
# Should show 2 python processes
```

**Check 4: Data in PostgreSQL**
```powershell
$env:PGPASSWORD='root'
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -h localhost -d n4_analytics -c "SELECT COUNT(*) FROM edi_error_analytics;"
```

### No Data Showing?

**Verify table exists:**
```powershell
docker exec postgres_analytics psql -U analytics_user -d analytics_db -c "\dt"
```

**Check connection:**
```
Power BI → Transform Data → Data source settings
Verify: localhost:5432, n4_analytics
```

---

## 📈 Performance Tuning

### For Production

1. **Refresh Interval**: 30-60 seconds (not 5-10)
2. **Indexes**: Already created on PostgreSQL
3. **Filters**: Add date filters (Today, This Week, etc.)
4. **Aggregations**: Use measures instead of calculated columns

### Optimal Settings
- DirectQuery: Always
- Auto-refresh: 30 seconds minimum in production
- Visuals: Max 5-10 per page
- Data range: Last 7-30 days only

---

## 📝 Example DAX Measures

### Errors Today
```DAX
Errors Today = 
CALCULATE(
    COUNT(edi_error_analytics[id]),
    edi_error_analytics[inserted_at] >= TODAY()
)
```

### Critical Errors
```DAX
Critical Errors = 
CALCULATE(
    COUNT(edi_error_analytics[id]),
    edi_error_analytics[severity] = "CRITICAL"
)
```

### Errors This Hour
```DAX
Errors This Hour = 
CALCULATE(
    COUNT(edi_error_analytics[id]),
    edi_error_analytics[inserted_at] >= NOW() - TIME(1,0,0)
)
```

### Error Rate Per Hour
```DAX
Avg Errors Per Hour = 
VAR TotalErrors = COUNT(edi_error_analytics[id])
VAR TotalHours = DATEDIFF(MIN(edi_error_analytics[inserted_at]), MAX(edi_error_analytics[inserted_at]), HOUR)
RETURN
DIVIDE(TotalErrors, TotalHours, 0)
```

---

## 🚀 Quick Reference

| What | How | Where |
|------|-----|-------|
| Check data | `test-pipeline.ps1` | PowerShell |
| PostgreSQL count | psql command | See above |
| Power BI refresh | Auto (every 10s) | Format → Page refresh |
| Insert test data | `test-pipeline.ps1` | PowerShell |
| Producer logs | Console window | Background |
| Consumer logs | Console window | Background |

---

## 🎓 Learning Path

### Beginner
1. ✓ Connect Power BI to PostgreSQL
2. ✓ Create basic card visual
3. ✓ Enable auto-refresh
4. ✓ Test with one insert

### Intermediate
1. Add severity breakdown pie chart
2. Add time-series line chart
3. Create dashboard with multiple visuals
4. Add filters (date, severity)

### Advanced
1. Create calculated measures
2. Add conditional formatting
3. Set up alerts in Power BI Service
4. Create drill-through pages

---

## 📞 Support

### Check System Status
```powershell
& "C:\powerbi work\check-status.ps1"
```

### Restart Services
```powershell
# Stop
Stop-Process -Name python -Force

# Start Producer
cd "C:\powerbi work\producer"
Start-Process python -ArgumentList "-u", "main.py" -NoNewWindow

# Start Consumer
cd "C:\powerbi work\consumer"
Start-Process python -ArgumentList "-u", "main_postgres.py" -NoNewWindow
```

---

## 🎉 Success Checklist

- [ ] Power BI connected to PostgreSQL (DirectQuery)
- [ ] Card visual showing error count
- [ ] Auto-refresh enabled (10 seconds)
- [ ] Test script increases count
- [ ] Power BI card updates within 10-20 seconds
- [ ] Multiple visuals showing severity, time trends
- [ ] Dashboard looks professional

**When all checked = MISSION ACCOMPLISHED!** 🚀

---

## Next: Publish to Power BI Service

Once your dashboard is working:

1. **Publish** → Power BI Service
2. **Configure gateway** for live connection
3. **Set up schedules** for refresh
4. **Share** with team
5. **Set alerts** for thresholds

Full guide: Microsoft Power BI Documentation

---

**You now have a fully functional real-time analytics pipeline!**

Every EDI error → Captured within seconds → Visible in Power BI! ✨

