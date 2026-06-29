# ==============================================================================
# RESTART CONSUMER WITH UPDATED CONFIGURATION
# ==============================================================================

Write-Host ""
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "   RESTARTING CONSUMER WITH CORRECT DATABASE CONFIGURATION" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

# Stop existing Python processes
Write-Host "Stopping existing Python processes..." -ForegroundColor Yellow

$pythonProcesses = Get-Process python -ErrorAction SilentlyContinue

if ($pythonProcesses) {
    Write-Host "Found $($pythonProcesses.Count) Python process(es)" -ForegroundColor Cyan
    $pythonProcesses | ForEach-Object {
        Write-Host "  Stopping process ID: $($_.Id)" -ForegroundColor White
        Stop-Process -Id $_.Id -Force
    }
    Write-Host "OK - Python processes stopped" -ForegroundColor Green
} else {
    Write-Host "No Python processes to stop" -ForegroundColor Gray
}

Write-Host ""

# Wait a moment
Write-Host "Waiting 2 seconds..." -ForegroundColor Gray
Start-Sleep -Seconds 2

Write-Host ""
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "   READY TO START PRODUCER AND CONSUMER" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "NEXT STEPS:" -ForegroundColor Yellow
Write-Host ""
Write-Host "1. START PRODUCER (Terminal Window #1):" -ForegroundColor Cyan
Write-Host "   cd 'C:\powerbi work\producer'" -ForegroundColor White
Write-Host "   python main.py" -ForegroundColor White
Write-Host ""
Write-Host "2. START CONSUMER (Terminal Window #2):" -ForegroundColor Cyan
Write-Host "   cd 'C:\powerbi work\consumer'" -ForegroundColor White
Write-Host "   python main_postgres.py" -ForegroundColor White
Write-Host ""
Write-Host "3. TEST THE PIPELINE:" -ForegroundColor Cyan
Write-Host "   - Open SSMS and run: insert-test-data-ssms.sql" -ForegroundColor White
Write-Host "   - Wait 5-10 seconds" -ForegroundColor White
Write-Host "   - Check consumer terminal for 'Inserted record' messages" -ForegroundColor White
Write-Host ""
Write-Host "4. VERIFY IN POSTGRESQL:" -ForegroundColor Cyan
Write-Host "   .\verify-pipeline-simple.ps1" -ForegroundColor White
Write-Host ""
Write-Host "5. CONNECT POWER BI:" -ForegroundColor Cyan
Write-Host "   See: powerbi-connection-guide.md" -ForegroundColor White
Write-Host ""

Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Updated Configuration:" -ForegroundColor Yellow
Write-Host "  Database: analytics_db" -ForegroundColor White
Write-Host "  Username: analytics_user" -ForegroundColor White
Write-Host "  Password: analytics_pass" -ForegroundColor White
Write-Host ""

