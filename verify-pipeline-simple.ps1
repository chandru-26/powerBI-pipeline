# ==============================================================================
# VERIFY CDC PIPELINE TO POWER BI - Simple Version
# ==============================================================================

Write-Host ""
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "   VERIFY CDC PIPELINE: SQL Server -> Kafka -> PostgreSQL -> Power BI" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

# ==============================================================================
# 1. CHECK DOCKER SERVICES
# ==============================================================================
Write-Host "[1/6] Checking Docker Services..." -ForegroundColor Yellow
Write-Host ""

try {
    $containers = docker ps --format "table {{.Names}}\t{{.Status}}" 2>&1
    if ($LASTEXITCODE -eq 0) {
        $containers | Write-Host
        Write-Host "OK - Docker containers are running" -ForegroundColor Green
    } else {
        Write-Host "WARNING - No Docker containers running!" -ForegroundColor Red
    }
} catch {
    Write-Host "ERROR - Cannot connect to Docker" -ForegroundColor Red
}

Write-Host ""

# ==============================================================================
# 2. CHECK POSTGRESQL DATA
# ==============================================================================
Write-Host "[2/6] Checking PostgreSQL Database..." -ForegroundColor Yellow
Write-Host ""

try {
    Write-Host "Latest records in edi_error_analytics:" -ForegroundColor Cyan
    $pgResult = docker exec postgres_local psql -U postgres -d n4_analytics -c "SELECT id, gkey, severity, created FROM edi_error_analytics ORDER BY id DESC LIMIT 5;" 2>&1

    if ($LASTEXITCODE -eq 0) {
        $pgResult | Write-Host
        Write-Host "OK - PostgreSQL connection successful" -ForegroundColor Green
    } else {
        Write-Host "WARNING - PostgreSQL query failed" -ForegroundColor Yellow
        $pgResult | Write-Host
    }
} catch {
    Write-Host "ERROR - Cannot connect to PostgreSQL" -ForegroundColor Red
}

Write-Host ""

# ==============================================================================
# 3. CHECK RECORD COUNT IN POSTGRESQL
# ==============================================================================
Write-Host "[3/6] PostgreSQL Statistics..." -ForegroundColor Yellow
Write-Host ""

try {
    $countResult = docker exec postgres_analytics psql -U postgres -d n4_analytics -c "SELECT COUNT(*) as total_records FROM edi_error_analytics;" 2>&1
    $countResult | Write-Host

    $severityResult = docker exec postgres_analytics psql -U postgres -d n4_analytics -c "SELECT severity, COUNT(*) as count FROM edi_error_analytics GROUP BY severity;" 2>&1
    $severityResult | Write-Host
} catch {
    Write-Host "Could not retrieve statistics" -ForegroundColor Yellow
}

Write-Host ""

# ==============================================================================
# 4. CHECK PYTHON PROCESSES
# ==============================================================================
Write-Host "[4/6] Checking Producer/Consumer Processes..." -ForegroundColor Yellow
Write-Host ""

$pythonProcesses = Get-Process python -ErrorAction SilentlyContinue

if ($pythonProcesses) {
    Write-Host "OK - Python processes running:" -ForegroundColor Green
    $pythonProcesses | Select-Object Id, ProcessName, StartTime | Format-Table -AutoSize
} else {
    Write-Host "WARNING - No Python processes found" -ForegroundColor Yellow
    Write-Host "  Producer/Consumer may not be running" -ForegroundColor Yellow
}

Write-Host ""

# ==============================================================================
# 5. CHECK CSV OUTPUT FILE
# ==============================================================================
Write-Host "[5/6] Checking Consumer Output File..." -ForegroundColor Yellow
Write-Host ""

$csvPath = "C:\powerbi work\pentaho\staging\edi_error_events.csv"

if (Test-Path $csvPath) {
    $csvStats = Get-Item $csvPath
    Write-Host "OK - CSV file exists: $csvPath" -ForegroundColor Green
    Write-Host "  Size: $($csvStats.Length) bytes" -ForegroundColor Cyan
    Write-Host "  Last Modified: $($csvStats.LastWriteTime)" -ForegroundColor Cyan
} else {
    Write-Host "WARNING - CSV file not found: $csvPath" -ForegroundColor Yellow
}

Write-Host ""

# ==============================================================================
# 6. CHECK KAFKA UI
# ==============================================================================
Write-Host "[6/6] Checking Kafka UI..." -ForegroundColor Yellow
Write-Host ""

try {
    $kafkaUI = Invoke-WebRequest -Uri "http://localhost:8080" -UseBasicParsing -TimeoutSec 5 -ErrorAction SilentlyContinue
    if ($kafkaUI.StatusCode -eq 200) {
        Write-Host "OK - Kafka UI is accessible at http://localhost:8080" -ForegroundColor Green
    }
} catch {
    Write-Host "WARNING - Kafka UI not accessible at http://localhost:8080" -ForegroundColor Yellow
}

Write-Host ""

# ==============================================================================
# SUMMARY
# ==============================================================================
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "   NEXT STEPS TO TEST END-TO-END" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "1. INSERT DATA IN SSMS:" -ForegroundColor Yellow
Write-Host "   Open file: insert-test-data-ssms.sql" -ForegroundColor White
Write-Host "   Execute in SQL Server Management Studio" -ForegroundColor White
Write-Host ""

Write-Host "2. WAIT 5-10 SECONDS" -ForegroundColor Yellow
Write-Host "   For CDC pipeline to process the changes" -ForegroundColor White
Write-Host ""

Write-Host "3. VERIFY IN POSTGRESQL:" -ForegroundColor Yellow
Write-Host "   Open file: verify-powerbi-data.sql" -ForegroundColor White
Write-Host "   Execute in pgAdmin or psql" -ForegroundColor White
Write-Host ""

Write-Host "4. CONNECT POWER BI:" -ForegroundColor Yellow
Write-Host "   - Get Data -> PostgreSQL Database" -ForegroundColor White
Write-Host "   - Server: localhost" -ForegroundColor White
Write-Host "   - Database: analytics_db" -ForegroundColor White
Write-Host "   - Username: analytics_user, Password: analytics_pass" -ForegroundColor White
Write-Host "   - Table: vw_edi_error_summary" -ForegroundColor White
Write-Host ""

Write-Host "5. READ GUIDE:" -ForegroundColor Yellow
Write-Host "   See: powerbi-connection-guide.md" -ForegroundColor White
Write-Host ""

Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""



