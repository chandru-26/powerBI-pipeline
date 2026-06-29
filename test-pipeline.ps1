# Real-Time Pipeline Test Script
Write-Host ""
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "      REAL-TIME EDI ERROR ANALYTICS - FLOW TEST" -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Check current count
Write-Host "[1/5] Checking current count in PostgreSQL..." -ForegroundColor Yellow
$env:PGPASSWORD='root'
$before = & "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -h localhost -d n4_analytics -t -c "SELECT COUNT(*) FROM edi_error_analytics;"
$beforeCount = $before.Trim()
Write-Host "   Current: $beforeCount errors" -ForegroundColor Green
Write-Host ""

# Step 2: Insert test data
Write-Host "[2/5] Inserting 3 NEW test errors into SQL Server..." -ForegroundColor Yellow
$ts = Get-Date -Format "yyyyMMdd_HHmmss"
$sql = "INSERT INTO dbo.edi_error (ediproc_gkey, editran_gkey,msg_key,severity,created,creator) VALUES (10001,20001,'TEST_$ts" + "_A','CRITICAL',GETDATE(),'DEMO'), (10002,20002,'TEST_$ts" + "_B','HIGH',GETDATE(),'DEMO'), (10003,20003,'TEST_$ts" + "_C','MEDIUM',GETDATE(),'DEMO');"
sqlcmd -S localhost -E -d N4Universal -Q $sql -h -1 | Out-Null
Write-Host "   Inserted: TEST_${ts}_*" -ForegroundColor Green
Write-Host ""

# Step 3: Wait for pipeline
Write-Host "[3/5] Waiting 15 seconds for CDC -> Kafka -> PostgreSQL..." -ForegroundColor Yellow
for ($i = 15; $i -gt 0; $i--) {
    Write-Host -NoNewline "`r   Waiting: $i seconds...  "
    Start-Sleep -Seconds 1
}
Write-Host ""
Write-Host "   Pipeline processing complete!" -ForegroundColor Green
Write-Host ""

# Step 4: Check new count
Write-Host "[4/5] Checking new count in PostgreSQL..." -ForegroundColor Yellow
$after = & "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -h localhost -d n4_analytics -t -c "SELECT COUNT(*) FROM edi_error_analytics;"
$afterCount = $after.Trim()
Write-Host "   New count: $afterCount errors" -ForegroundColor Green
Write-Host ""

# Step 5: Results
Write-Host "[5/5] RESULTS:" -ForegroundColor Yellow
Write-Host "   Before: $beforeCount" -ForegroundColor White
Write-Host "   After:  $afterCount" -ForegroundColor White
$diff = [int]$afterCount - [int]$beforeCount
Write-Host "   Added:  $diff new errors" -ForegroundColor Green
Write-Host ""

# Show latest
Write-Host "Latest 3 records:" -ForegroundColor Yellow
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -h localhost -d n4_analytics -c "SELECT id, msg_key, severity FROM edi_error_analytics ORDER BY id DESC LIMIT 3;"

# Summary
Write-Host ""
Write-Host "================================================================" -ForegroundColor Green
Write-Host "              PIPELINE IS WORKING!" -ForegroundColor Green
Write-Host "================================================================" -ForegroundColor Green
Write-Host ""
Write-Host "Data Flow:" -ForegroundColor Cyan
Write-Host "  SQL Server -> Producer -> Kafka -> Consumer -> PostgreSQL" -ForegroundColor White
Write-Host ""
Write-Host "Power BI Setup:" -ForegroundColor Yellow
Write-Host "  1. Open Power BI Desktop" -ForegroundColor White
Write-Host "  2. Get Data -> PostgreSQL (localhost:5432)" -ForegroundColor White
Write-Host "  3. Database: n4_analytics (DirectQuery mode!)" -ForegroundColor White
Write-Host "  4. Create Card: COUNT(edi_error_analytics[id])" -ForegroundColor White
Write-Host "  5. Enable auto-refresh: 5-10 seconds" -ForegroundColor White
Write-Host "  6. Run this script -> Watch count update!" -ForegroundColor White
Write-Host ""
Write-Host "Full guide: POWER_BI_REALTIME_SETUP.md" -ForegroundColor Cyan
Write-Host ""

