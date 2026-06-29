# ==============================================================================
# VERIFY COMPLETE CDC PIPELINE TO POWER BI
# ==============================================================================

Write-Host ""
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "   VERIFY CDC PIPELINE: SQL Server → Kafka → PostgreSQL → Power BI" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

# ==============================================================================
# 1. CHECK DOCKER SERVICES
# ==============================================================================
Write-Host "[1/5] Checking Docker Services..." -ForegroundColor Yellow
Write-Host ""

$containers = docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | Select-Object -Skip 1

if ($containers) {
    docker ps --format "table {{.Names}}\t{{.Status}}" | Out-String | Write-Host
    Write-Host "✓ Docker containers are running" -ForegroundColor Green
} else {
    Write-Host "✗ No Docker containers running!" -ForegroundColor Red
    Write-Host "  Please run: docker-compose up -d" -ForegroundColor Yellow
}

Write-Host ""

# ==============================================================================
# 2. CHECK SQL SERVER CONNECTION & LATEST DATA
# ==============================================================================
Write-Host "[2/5] Checking SQL Server (edi_error table)..." -ForegroundColor Yellow
Write-Host ""

$sqlQuery = @"
USE N4Universal;
SELECT TOP 5
    gkey,
    msg_key,
    severity,
    CONVERT(VARCHAR(19), created, 120) AS created,
    creator
FROM edi_error
ORDER BY gkey DESC;
"@

try {
    Write-Host "Latest records in SQL Server edi_error table:" -ForegroundColor Cyan
    sqlcmd -S localhost -U sa -P "YourStrong@Passw0rd" -Q $sqlQuery -s "|" -W -h -1 2>&1 | Write-Host
    Write-Host "✓ SQL Server connection successful" -ForegroundColor Green
} catch {
    Write-Host "✗ Cannot connect to SQL Server" -ForegroundColor Red
    Write-Host "  Error: $_" -ForegroundColor Yellow
}

Write-Host ""

# ==============================================================================
# 3. CHECK KAFKA TOPICS & MESSAGES
# ==============================================================================
Write-Host "[3/5] Checking Kafka Topics..." -ForegroundColor Yellow
Write-Host ""

try {
    # Check if Kafka UI is accessible
    $kafkaUI = Invoke-WebRequest -Uri "http://localhost:8080" -UseBasicParsing -TimeoutSec 5 -ErrorAction SilentlyContinue
    if ($kafkaUI.StatusCode -eq 200) {
        Write-Host "✓ Kafka UI is accessible at http://localhost:8080" -ForegroundColor Green
        Write-Host "  Open in browser to view topic: edi_error_events" -ForegroundColor Cyan
    }
} catch {
    Write-Host "⚠ Kafka UI not accessible at http://localhost:8080" -ForegroundColor Yellow
}

Write-Host ""

# ==============================================================================
# 4. CHECK POSTGRESQL DATA
# ==============================================================================
Write-Host "[4/5] Checking PostgreSQL (edi_error_analytics table)..." -ForegroundColor Yellow
Write-Host ""

$pgQuery = "SELECT id, gkey, msg_key as error_code, severity, TO_CHAR(created, 'YYYY-MM-DD HH24:MI:SS') as created, cdc_operation, TO_CHAR(inserted_at, 'YYYY-MM-DD HH24:MI:SS') as received_at FROM edi_error_analytics ORDER BY id DESC LIMIT 5;"

try {
    Write-Host "Latest records in PostgreSQL edi_error_analytics table:" -ForegroundColor Cyan

    # Try to connect to PostgreSQL via docker
    $pgResult = docker exec postgres_local psql -U postgres -d n4_analytics -c $pgQuery 2>&1

    if ($LASTEXITCODE -eq 0) {
        $pgResult | Write-Host
        Write-Host "✓ PostgreSQL connection successful" -ForegroundColor Green
    } else {
        Write-Host "✗ PostgreSQL query failed" -ForegroundColor Red
        $pgResult | Write-Host
    }
} catch {
    Write-Host "✗ Cannot connect to PostgreSQL" -ForegroundColor Red
    Write-Host "  Error: $_" -ForegroundColor Yellow
}

Write-Host ""

# ==============================================================================
# 5. CHECK DATA STATISTICS
# ==============================================================================
Write-Host "[5/5] Data Pipeline Statistics..." -ForegroundColor Yellow
Write-Host ""

$statsQuery = "SELECT 'Total Records' as metric, COUNT(*)::text as value FROM edi_error_analytics UNION ALL SELECT 'Latest Insert' as metric, TO_CHAR(MAX(inserted_at), 'YYYY-MM-DD HH24:MI:SS') as value FROM edi_error_analytics UNION ALL SELECT 'ERROR Count' as metric, COUNT(*)::text as value FROM edi_error_analytics WHERE severity = 'ERROR' UNION ALL SELECT 'WARNING Count' as metric, COUNT(*)::text as value FROM edi_error_analytics WHERE severity = 'WARNING' UNION ALL SELECT 'INFO Count' as metric, COUNT(*)::text as value FROM edi_error_analytics WHERE severity = 'INFO';"

try {
    Write-Host "PostgreSQL Analytics Summary:" -ForegroundColor Cyan
    docker exec postgres_local psql -U postgres -d n4_analytics -c $statsQuery 2>&1 | Write-Host
} catch {
    Write-Host "Could not retrieve statistics" -ForegroundColor Yellow
}

Write-Host ""

# ==============================================================================
# 6. CHECK CONSUMER/PRODUCER STATUS
# ==============================================================================
Write-Host "[6/5] Checking Python Processes..." -ForegroundColor Yellow
Write-Host ""

$pythonProcesses = Get-Process python -ErrorAction SilentlyContinue

if ($pythonProcesses) {
    Write-Host "✓ Python processes running:" -ForegroundColor Green
    $pythonProcesses | Select-Object Id, ProcessName, StartTime | Format-Table -AutoSize | Out-String | Write-Host
} else {
    Write-Host "⚠ No Python processes found" -ForegroundColor Yellow
    Write-Host "  Producer/Consumer may not be running" -ForegroundColor Yellow
}

Write-Host ""

# ==============================================================================
# 7. CHECK CSV OUTPUT (Consumer File)
# ==============================================================================
Write-Host "[7/5] Checking Consumer Output File..." -ForegroundColor Yellow
Write-Host ""

$csvPath = "C:\powerbi work\pentaho\staging\edi_error_events.csv"

if (Test-Path $csvPath) {
    $csvStats = Get-Item $csvPath
    Write-Host "✓ CSV file exists: $csvPath" -ForegroundColor Green
    Write-Host "  Size: $($csvStats.Length) bytes" -ForegroundColor Cyan
    Write-Host "  Last Modified: $($csvStats.LastWriteTime)" -ForegroundColor Cyan

    # Show last 5 lines
    Write-Host ""
    Write-Host "Last 5 lines from CSV:" -ForegroundColor Cyan
    Get-Content $csvPath -Tail 5 | Write-Host
} else {
    Write-Host "✗ CSV file not found: $csvPath" -ForegroundColor Red
}

Write-Host ""

# ==============================================================================
# SUMMARY & RECOMMENDATIONS
# ==============================================================================
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "   SUMMARY & NEXT STEPS" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "TO TEST THE COMPLETE PIPELINE:" -ForegroundColor Yellow
Write-Host ""
Write-Host "1. Insert data in SSMS:" -ForegroundColor White
Write-Host "   - Run file: insert-test-data-ssms.sql" -ForegroundColor Cyan
Write-Host ""
Write-Host "2. Wait 5-10 seconds for CDC processing" -ForegroundColor White
Write-Host ""
Write-Host "3. Verify in PostgreSQL:" -ForegroundColor White
Write-Host "   - Run file: verify-powerbi-data.sql in pgAdmin" -ForegroundColor Cyan
Write-Host ""
Write-Host "4. Open Power BI Desktop:" -ForegroundColor White
Write-Host "   - Get Data → PostgreSQL Database" -ForegroundColor Cyan
Write-Host "   - Server: localhost" -ForegroundColor Cyan
Write-Host "   - Database: n4_analytics" -ForegroundColor Cyan
Write-Host "   - Select table: vw_edi_error_summary" -ForegroundColor Cyan
Write-Host ""
Write-Host "5. Create Visualizations:" -ForegroundColor White
Write-Host "   - See powerbi-connection-guide.md for examples" -ForegroundColor Cyan
Write-Host ""

Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

# Pause to review
Write-Host "Press any key to exit..." -ForegroundColor Gray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")



