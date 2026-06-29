# Project Monitoring Script
# Run this to check the status of all components

Write-Host "`n╔════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║     Real-Time Analytics Platform - Monitor        ║" -ForegroundColor Cyan
Write-Host "╚════════════════════════════════════════════════════╝`n" -ForegroundColor Cyan

# 1. Docker Containers
Write-Host "[DOCKER] Containers:" -ForegroundColor Yellow
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | Out-String | Write-Host

# 2. Python Processes
Write-Host "`n[PYTHON] Processes:" -ForegroundColor Yellow
$pythonProcs = Get-Process python -ErrorAction SilentlyContinue
if ($pythonProcs) {
    $pythonProcs | ForEach-Object {
        Write-Host "   PID: $($_.Id) - Started: $($_.StartTime) - Memory: $([math]::Round($_.WorkingSet64/1MB, 2)) MB" -ForegroundColor Green
    }
} else {
    Write-Host "   ⚠️  No Python processes running!" -ForegroundColor Red
    Write-Host "   Start them with:"
    Write-Host "      cd 'C:\powerbi work\producer'; python main.py"
    Write-Host "      cd 'C:\powerbi work\consumer'; python main.py"
}

# 3. Kafka Topics
Write-Host "`n📨 Kafka Topics:" -ForegroundColor Yellow
try {
    $topics = docker exec kafka kafka-topics --list --bootstrap-server localhost:9092 2>$null
    if ($topics) {
        $topics | ForEach-Object { Write-Host "   - $_" -ForegroundColor Green }
    } else {
        Write-Host "   No topics created yet (will be auto-created when producer sends first message)" -ForegroundColor Gray
    }
} catch {
    Write-Host "   ⚠️  Unable to connect to Kafka" -ForegroundColor Red
}

# 4. LSN Tracking Files
Write-Host "`n📝 LSN Tracking Files (Producer State):" -ForegroundColor Yellow
$lsnFiles = Get-ChildItem "C:\powerbi work\producer\*_lsn.txt" -ErrorAction SilentlyContinue
if ($lsnFiles) {
    $lsnFiles | ForEach-Object {
        $content = Get-Content $_.FullName -Raw
        Write-Host "   ✓ $($_.Name): $($content.Substring(0, [Math]::Min(20, $content.Length)))..." -ForegroundColor Green
    }
} else {
    Write-Host "   ⚠️  No LSN files yet (Producer hasn't connected to SQL Server CDC)" -ForegroundColor Yellow
}

# 5. Staging Files
Write-Host "`n📂 Staging Files (Consumer Output):" -ForegroundColor Yellow
$stagingFiles = Get-ChildItem "C:\powerbi work\pentaho\staging\*.csv" -ErrorAction SilentlyContinue
if ($stagingFiles) {
    $stagingFiles | ForEach-Object {
        $lineCount = (Get-Content $_.FullName | Measure-Object -Line).Lines
        $size = [math]::Round($_.Length/1KB, 2)
        Write-Host "   + $($_.Name): $lineCount lines, $size KB" -ForegroundColor Green
    }
} else {
    Write-Host "   No CSV files yet (waiting for Kafka messages)" -ForegroundColor Gray
}

# 6. Database Connectivity Check
Write-Host "`n💾 Database Status:" -ForegroundColor Yellow

# Check SQL Server
try {
    $sqlCheck = docker ps --filter "name=sqlserver" --format "{{.Names}}" 2>$null
    if ($sqlCheck) {
        Write-Host "   ✓ SQL Server (Docker): Running" -ForegroundColor Green
    } else {
        Write-Host "   ℹ️  SQL Server: Using local installation (not in Docker)" -ForegroundColor Cyan
    }
} catch {
    Write-Host "   ⚠️  SQL Server status unknown" -ForegroundColor Yellow
}

# Check PostgreSQL
try {
    $pgCheck = docker ps --filter "name=postgres" --format "{{.Names}}" 2>$null
    if ($pgCheck) {
        Write-Host "   ✓ PostgreSQL (Docker): Running" -ForegroundColor Green
    } else {
        Write-Host "   ℹ️  PostgreSQL: Using local installation (not in Docker)" -ForegroundColor Cyan
    }
} catch {
    Write-Host "   ⚠️  PostgreSQL status unknown" -ForegroundColor Yellow
}

# 7. Useful Links
Write-Host "`n[ACCESS] Points:" -ForegroundColor Yellow
Write-Host "   Kafka UI: http://localhost:8080" -ForegroundColor Cyan
Write-Host "   SQL Server: localhost,1433" -ForegroundColor Cyan
Write-Host "   PostgreSQL: localhost:5432" -ForegroundColor Cyan

# 8. Quick Actions
Write-Host "`n[!] Quick Actions:" -ForegroundColor Yellow
Write-Host "   View Kafka UI: http://localhost:8080"
Write-Host "   Stop all: docker-compose down; Stop-Process -Name python -Force"

Write-Host ""






