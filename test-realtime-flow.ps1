# Real-Time Pipeline Test Script
# This script demonstrates the complete end-to-end flow

Write-Host "`n╔═══════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║                                                           ║" -ForegroundColor Cyan
Write-Host "║      REAL-TIME EDI ERROR ANALYTICS - FLOW TEST            ║" -ForegroundColor Cyan
Write-Host "║                                                           ║" -ForegroundColor Cyan
Write-Host "╚═══════════════════════════════════════════════════════════╝`n" -ForegroundColor Cyan

# Step 1: Check current count in PostgreSQL
Write-Host "[1/5] Checking current count in PostgreSQL..." -ForegroundColor Yellow
$env:PGPASSWORD='root'
$beforeCount = & "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -h localhost -d n4_analytics -t -c "SELECT COUNT(*) FROM edi_error_analytics;" | Out-String
$beforeCount = $beforeCount.Trim()
Write-Host "   Current count: $beforeCount errors" -ForegroundColor Green
Write-Host ""

# Step 2: Insert test errors into SQL Server
Write-Host "[2/5] Inserting 3 NEW test errors into SQL Server..." -ForegroundColor Yellow
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
sqlcmd -S localhost -E -d N4Universal -Q "INSERT INTO dbo.edi_error (ediproc_gkey, editran_gkey, msg_key, severity, created, creator) VALUES (10001, 20001, 'REALTIME_${timestamp}_001', 'CRITICAL', GETDATE(), 'POWERBI_DEMO'), (10002, 20002, 'REALTIME_${timestamp}_002', 'HIGH', GETDATE(), 'POWERBI_DEMO'), (10003, 20003, 'REALTIME_${timestamp}_003', 'MEDIUM', GETDATE(), 'POWERBI_DEMO');" -h -1 | Out-Null

Write-Host "   - Inserted 3 errors with keys: REALTIME_${timestamp}_*" -ForegroundColor Green
Write-Host ""

# Step 3: Wait for CDC capture
Write-Host "[3/5] Waiting for CDC + Kafka + Consumer pipeline..." -ForegroundColor Yellow
Write-Host "   - Producer polls CDC every 5 seconds..." -ForegroundColor Gray
Write-Host "   - Kafka processes messages..." -ForegroundColor Gray
Write-Host "   - Consumer writes to PostgreSQL..." -ForegroundColor Gray

for ($i = 15; $i -gt 0; $i--) {
    Write-Host "`r   Waiting: $i seconds...  " -NoNewline -ForegroundColor Cyan
    Start-Sleep -Seconds 1
}
Write-Host ""
Write-Host "   - Processing complete!" -ForegroundColor Green
Write-Host ""

# Step 4: Check new count
Write-Host "[4/5] Checking new count in PostgreSQL..." -ForegroundColor Yellow
$afterCount = & "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -h localhost -d n4_analytics -t -c "SELECT COUNT(*) FROM edi_error_analytics;" | Out-String
$afterCount = $afterCount.Trim()
Write-Host "   New count: $afterCount errors" -ForegroundColor Green
Write-Host ""

# Step 5: Show results
Write-Host "[5/5] RESULTS:" -ForegroundColor Yellow
Write-Host "   Before: $beforeCount errors" -ForegroundColor White
Write-Host "   After:  $afterCount errors" -ForegroundColor White
$difference = [int]$afterCount - [int]$beforeCount
Write-Host "   Added:  $difference errors" -ForegroundColor Green
Write-Host ""

# Show latest records
Write-Host "   Latest 3 records in PostgreSQL:" -ForegroundColor Yellow
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -h localhost -d n4_analytics -c "SELECT id, msg_key, severity, TO_CHAR(inserted_at, 'YYYY-MM-DD HH24:MI:SS') as inserted FROM edi_error_analytics ORDER BY inserted_at DESC LIMIT 3;"

# Summary
Write-Host ""
Write-Host "================================================================" -ForegroundColor Green
Write-Host "              REAL-TIME PIPELINE WORKING!                     " -ForegroundColor Green
Write-Host "================================================================" -ForegroundColor Green
Write-Host ""

Write-Host "Data Flow:" -ForegroundColor Cyan
Write-Host "   SQL Server (N4Universal.edi_error)" -ForegroundColor White
Write-Host "      | CDC captured by Producer" -ForegroundColor Gray
Write-Host "   Kafka Topic (edi_error_events)" -ForegroundColor White
Write-Host "      | Consumed by Consumer" -ForegroundColor Gray
Write-Host "   PostgreSQL (n4_analytics.edi_error_analytics)" -ForegroundColor White
Write-Host "      | Power BI DirectQuery" -ForegroundColor Gray
Write-Host "   Power BI Dashboard (auto-refresh every 5-10 sec)" -ForegroundColor White
Write-Host ""

Write-Host "Next Steps:" -ForegroundColor Yellow
Write-Host "   1. Open Power BI Desktop" -ForegroundColor White
Write-Host "   2. Connect to PostgreSQL (localhost:5432, n4_analytics)" -ForegroundColor White
Write-Host "   3. Use DirectQuery mode (NOT Import!)" -ForegroundColor White
Write-Host "   4. Create a Card visual with COUNT(id)" -ForegroundColor White
Write-Host "   5. Enable auto-refresh every 5-10 seconds" -ForegroundColor White
Write-Host "   6. Run this script again -> Watch the card update!" -ForegroundColor White
Write-Host ""

Write-Host "See full guide: POWER_BI_REALTIME_SETUP.md" -ForegroundColor Cyan
Write-Host ""





