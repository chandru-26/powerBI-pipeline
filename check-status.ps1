# Project Monitoring Script - Simple version
# Run this to check the status of all components

Write-Host "`n=== Real-Time Analytics Platform - Monitor ===" -ForegroundColor Cyan
Write-Host ""

# 1. Docker Containers
Write-Host "[DOCKER] Containers:" -ForegroundColor Yellow
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | Out-String | Write-Host

# 2. Python Processes
Write-Host "[PYTHON] Processes:" -ForegroundColor Yellow
$pythonProcs = Get-Process python -ErrorAction SilentlyContinue
if ($pythonProcs) {
    $pythonProcs | ForEach-Object {
        Write-Host "   [OK] PID: $($_.Id) - Started: $($_.StartTime)" -ForegroundColor Green
    }
} else {
    Write-Host "   [!] No Python processes running!" -ForegroundColor Red
}

# 3. Kafka Topics
Write-Host "`n[KAFKA] Topics:" -ForegroundColor Yellow
try {
    $topics = docker exec kafka kafka-topics --list --bootstrap-server localhost:9092 2>$null
    if ($topics) {
        $topics | ForEach-Object { Write-Host "   - $_" -ForegroundColor Green }
    } else {
        Write-Host "   No topics created yet" -ForegroundColor Gray
    }
} catch {
    Write-Host "   [!] Unable to connect to Kafka" -ForegroundColor Red
}

# 4. LSN Tracking Files
Write-Host "`n[LSN] Tracking Files:" -ForegroundColor Yellow
$lsnFiles = Get-ChildItem "C:\powerbi work\producer\*_lsn.txt" -ErrorAction SilentlyContinue
if ($lsnFiles) {
    $lsnFiles | ForEach-Object {
        Write-Host "   [OK] $($_.Name)" -ForegroundColor Green
    }
} else {
    Write-Host "   [!] No LSN files yet (waiting for SQL Server)" -ForegroundColor Yellow
}

# 5. Staging Files
Write-Host "`n[STAGING] CSV Files:" -ForegroundColor Yellow
$stagingFiles = Get-ChildItem "C:\powerbi work\pentaho\staging\*.csv" -ErrorAction SilentlyContinue
if ($stagingFiles) {
    $stagingFiles | ForEach-Object {
        $lineCount = (Get-Content $_.FullName | Measure-Object -Line).Lines
        $size = [math]::Round($_.Length/1KB, 2)
        Write-Host "   [OK] $($_.Name): $lineCount lines, $size KB" -ForegroundColor Green
    }
} else {
    Write-Host "   No CSV files yet" -ForegroundColor Gray
}

# 6. Database Status
Write-Host "`n[DATABASE] Status:" -ForegroundColor Yellow
$sqlCheck = docker ps --filter "name=sqlserver" --format "{{.Names}}" 2>$null
if ($sqlCheck) {
    Write-Host "   [OK] SQL Server (Docker): Running" -ForegroundColor Green
} else {
    Write-Host "   [?] SQL Server: Local installation" -ForegroundColor Cyan
}

$pgCheck = docker ps --filter "name=postgres" --format "{{.Names}}" 2>$null
if ($pgCheck) {
    Write-Host "   [OK] PostgreSQL (Docker): Running" -ForegroundColor Green
} else {
    Write-Host "   [?] PostgreSQL: Local installation" -ForegroundColor Cyan
}

# 7. Access Points
Write-Host "`n[ACCESS] Points:" -ForegroundColor Yellow
Write-Host "   Kafka UI: http://localhost:8080" -ForegroundColor Cyan
Write-Host "   SQL Server: localhost,1433" -ForegroundColor Cyan
Write-Host "   PostgreSQL: localhost:5432" -ForegroundColor Cyan

Write-Host ""

