# ==============================================================================
# TEST FULL PIPELINE - Automated Test Script
# ==============================================================================

Write-Host ""
Write-Host "╔════════════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║           TESTING COMPLETE CDC PIPELINE                           ║" -ForegroundColor Cyan
Write-Host "║  SQL Server → Kafka → PostgreSQL → Power BI                       ║" -ForegroundColor Cyan
Write-Host "╚════════════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

# ==============================================================================
# STEP 1: Check Prerequisites
# ==============================================================================
Write-Host "[STEP 1/6] Checking Prerequisites..." -ForegroundColor Yellow
Write-Host ""

$allGood = $true

# Check Docker
try {
    $dockerPs = docker ps 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  ✓ Docker is running" -ForegroundColor Green
    } else {
        Write-Host "  ✗ Docker is not running - Start it: docker-compose up -d" -ForegroundColor Red
        $allGood = $false
    }
} catch {
    Write-Host "  ✗ Docker not found" -ForegroundColor Red
    $allGood = $false
}

# Check PostgreSQL service
$pgService = Get-Service -Name "postgresql-x64-18" -ErrorAction SilentlyContinue
if ($pgService -and $pgService.Status -eq "Running") {
    Write-Host "  ✓ PostgreSQL service is running" -ForegroundColor Green
} else {
    Write-Host "  ✗ PostgreSQL service not running - Start it: Start-Service postgresql-x64-18" -ForegroundColor Red
    $allGood = $false
}

# Check Python processes
$pythonProcs = Get-Process python -ErrorAction SilentlyContinue
if ($pythonProcs) {
    Write-Host "  ✓ Python processes found ($($pythonProcs.Count))" -ForegroundColor Green
} else {
    Write-Host "  ⚠ No Python processes - You need to start Producer and Consumer" -ForegroundColor Yellow
    Write-Host "    Terminal 1: cd producer; python main.py" -ForegroundColor Gray
    Write-Host "    Terminal 2: cd consumer; python main_postgres.py" -ForegroundColor Gray
}

Write-Host ""

if (-not $allGood) {
    Write-Host "⚠ Prerequisites not met. Fix issues above before continuing." -ForegroundColor Yellow
    Write-Host ""
    exit 1
}

# ==============================================================================
# STEP 2: Insert Test Data into SQL Server
# ==============================================================================
Write-Host "[STEP 2/6] Inserting Test Data into SQL Server..." -ForegroundColor Yellow
Write-Host ""

$timestamp = Get-Date -Format "HHmmss"
$testGkey = Get-Random -Minimum 10000 -Maximum 99999

$sqlInsert = @"
USE N4Universal;
INSERT INTO edi_error (
    ediproc_gkey,
    msg_key,
    severity,
    created,
    creator,
    msg_parms_string,
    is_active
)
VALUES (
    $testGkey,
    'PIPELINE_TEST_$timestamp',
    'ERROR',
    GETDATE(),
    'AUTO_TEST',
    'Testing full pipeline at $((Get-Date).ToString("yyyy-MM-dd HH:mm:ss"))',
    1
);
SELECT @@ROWCOUNT as inserted_rows, SCOPE_IDENTITY() as new_gkey;
"@

try {
    Write-Host "  Inserting record with gkey: $testGkey" -ForegroundColor Cyan
    $result = sqlcmd -S localhost -U sa -P "YourStrong@Passw0rd" -Q $sqlInsert -h -1 2>&1

    if ($LASTEXITCODE -eq 0) {
        Write-Host "  ✓ Data inserted successfully into SQL Server" -ForegroundColor Green
        Write-Host "    - gkey: $testGkey" -ForegroundColor Gray
        Write-Host "    - msg_key: PIPELINE_TEST_$timestamp" -ForegroundColor Gray
    } else {
        Write-Host "  ✗ Failed to insert data into SQL Server" -ForegroundColor Red
        Write-Host "  Error: $result" -ForegroundColor Yellow
        exit 1
    }
} catch {
    Write-Host "  ✗ SQL Server connection failed" -ForegroundColor Red
    Write-Host "  Error: $_" -ForegroundColor Yellow
    exit 1
}

Write-Host ""

# ==============================================================================
# STEP 3: Wait for Pipeline Processing
# ==============================================================================
Write-Host "[STEP 3/6] Waiting for Pipeline to Process..." -ForegroundColor Yellow
Write-Host ""

Write-Host "  Pipeline stages:" -ForegroundColor Cyan
Write-Host "    1. SQL Server CDC detects change (~2-5 seconds)" -ForegroundColor Gray
Write-Host "    2. Producer polls and publishes to Kafka (~5 seconds)" -ForegroundColor Gray
Write-Host "    3. Consumer reads from Kafka (~1 second)" -ForegroundColor Gray
Write-Host "    4. Consumer inserts into PostgreSQL (~1 second)" -ForegroundColor Gray
Write-Host ""

for ($i = 15; $i -gt 0; $i--) {
    Write-Host "`r  Waiting: $i seconds remaining..." -NoNewline -ForegroundColor Yellow
    Start-Sleep -Seconds 1
}
Write-Host "`r  ✓ Processing time elapsed (15 seconds)        " -ForegroundColor Green

Write-Host ""

# ==============================================================================
# STEP 4: Verify Data in PostgreSQL
# ==============================================================================
Write-Host "[STEP 4/6] Verifying Data in PostgreSQL..." -ForegroundColor Yellow
Write-Host ""

$pgCheck = @"
import psycopg2
import sys
try:
    conn = psycopg2.connect(host='localhost', database='n4_analytics', user='postgres', password='root')
    cursor = conn.cursor()
    cursor.execute("SELECT id, gkey, msg_key, severity, created FROM edi_error_analytics WHERE gkey = $testGkey ORDER BY id DESC LIMIT 1;")
    row = cursor.fetchone()
    if row:
        print(f'FOUND|{row[0]}|{row[1]}|{row[2]}|{row[3]}')
    else:
        print('NOT_FOUND')
    cursor.close()
    conn.close()
except Exception as e:
    print(f'ERROR|{str(e)}')
    sys.exit(1)
"@

$pgResult = python -c $pgCheck 2>&1

if ($pgResult -match "^FOUND") {
    $parts = $pgResult -split '\|'
    Write-Host "  ✓ Data found in PostgreSQL!" -ForegroundColor Green
    Write-Host "    - ID: $($parts[1])" -ForegroundColor Gray
    Write-Host "    - gkey: $($parts[2])" -ForegroundColor Gray
    Write-Host "    - msg_key: $($parts[3])" -ForegroundColor Gray
    Write-Host "    - severity: $($parts[4])" -ForegroundColor Gray
    $pipelineWorking = $true
} elseif ($pgResult -match "^NOT_FOUND") {
    Write-Host "  ✗ Data NOT found in PostgreSQL" -ForegroundColor Red
    Write-Host "    This means the pipeline is not working!" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  Troubleshooting:" -ForegroundColor Yellow
    Write-Host "    1. Check Producer terminal for errors" -ForegroundColor Gray
    Write-Host "    2. Check Consumer terminal for errors" -ForegroundColor Gray
    Write-Host "    3. Check Kafka UI: http://localhost:8080" -ForegroundColor Gray
    $pipelineWorking = $false
} else {
    Write-Host "  ✗ PostgreSQL connection error" -ForegroundColor Red
    Write-Host "  $pgResult" -ForegroundColor Yellow
    $pipelineWorking = $false
}

Write-Host ""

# ==============================================================================
# STEP 5: Check Record Count
# ==============================================================================
Write-Host "[STEP 5/6] Checking Total Records..." -ForegroundColor Yellow
Write-Host ""

$countCheck = @"
import psycopg2
try:
    conn = psycopg2.connect(host='localhost', database='n4_analytics', user='postgres', password='root')
    cursor = conn.cursor()
    cursor.execute('SELECT COUNT(*) FROM edi_error_analytics;')
    count = cursor.fetchone()[0]
    print(count)
    cursor.close()
    conn.close()
except Exception as e:
    print(0)
"@

$totalRecords = python -c $countCheck 2>&1

Write-Host "  Total records in PostgreSQL: $totalRecords" -ForegroundColor Cyan
Write-Host ""

# ==============================================================================
# STEP 6: Summary and Next Steps
# ==============================================================================
Write-Host "[STEP 6/6] Test Summary" -ForegroundColor Yellow
Write-Host ""

Write-Host "╔════════════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan

if ($pipelineWorking) {
    Write-Host "║                                                                    ║" -ForegroundColor Cyan
    Write-Host "║              ✅ ✅ ✅  PIPELINE IS WORKING!  ✅ ✅ ✅              ║" -ForegroundColor Green
    Write-Host "║                                                                    ║" -ForegroundColor Cyan
    Write-Host "╚════════════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Your data successfully flowed through the complete pipeline:" -ForegroundColor Green
    Write-Host ""
    Write-Host "  SQL Server (N4Universal.edi_error)" -ForegroundColor White
    Write-Host "       ↓" -ForegroundColor Gray
    Write-Host "  Producer (detected change)" -ForegroundColor White
    Write-Host "       ↓" -ForegroundColor Gray
    Write-Host "  Kafka (streamed message)" -ForegroundColor White
    Write-Host "       ↓" -ForegroundColor Gray
    Write-Host "  Consumer (processed message)" -ForegroundColor White
    Write-Host "       ↓" -ForegroundColor Gray
    Write-Host "  PostgreSQL (n4_analytics.edi_error_analytics)" -ForegroundColor White
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "NEXT STEP: Connect Power BI" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "1. Open Power BI Desktop" -ForegroundColor Yellow
    Write-Host "2. Get Data → PostgreSQL Database" -ForegroundColor Yellow
    Write-Host "   - Server: localhost" -ForegroundColor Gray
    Write-Host "   - Database: n4_analytics" -ForegroundColor Gray
    Write-Host "   - User: postgres" -ForegroundColor Gray
    Write-Host "   - Password: root" -ForegroundColor Gray
    Write-Host "3. Select: vw_edi_error_summary" -ForegroundColor Yellow
    Write-Host "4. Click Load" -ForegroundColor Yellow
    Write-Host "5. Click Refresh to see your $totalRecords records!" -ForegroundColor Yellow
    Write-Host ""
} else {
    Write-Host "║                                                                    ║" -ForegroundColor Cyan
    Write-Host "║              ❌ ❌ ❌  PIPELINE NOT WORKING  ❌ ❌ ❌              ║" -ForegroundColor Red
    Write-Host "║                                                                    ║" -ForegroundColor Cyan
    Write-Host "╚════════════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Data was inserted into SQL Server but did NOT reach PostgreSQL." -ForegroundColor Red
    Write-Host ""
    Write-Host "Troubleshooting Steps:" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "1. CHECK PRODUCER (Terminal 1):" -ForegroundColor Cyan
    Write-Host "   - Should show: 'Message delivered to edi_error_events'" -ForegroundColor Gray
    Write-Host "   - If not running: cd producer; python main.py" -ForegroundColor Gray
    Write-Host ""
    Write-Host "2. CHECK CONSUMER (Terminal 2):" -ForegroundColor Cyan
    Write-Host "   - Should show: 'Inserted record gkey=$testGkey'" -ForegroundColor Gray
    Write-Host "   - If not running: cd consumer; python main_postgres.py" -ForegroundColor Gray
    Write-Host ""
    Write-Host "3. CHECK KAFKA UI:" -ForegroundColor Cyan
    Write-Host "   - Open: http://localhost:8080" -ForegroundColor Gray
    Write-Host "   - Topic: edi_error_events" -ForegroundColor Gray
    Write-Host "   - Should have messages" -ForegroundColor Gray
    Write-Host ""
    Write-Host "4. CHECK DOCKER:" -ForegroundColor Cyan
    Write-Host "   - docker ps | findstr kafka" -ForegroundColor Gray
    Write-Host "   - Should show kafka, zookeeper, kafka-ui running" -ForegroundColor Gray
    Write-Host ""
}

Write-Host "╔════════════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║  For detailed explanation, see: HOW_TO_RUN_PROJECT.md             ║" -ForegroundColor Cyan
Write-Host "╚════════════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

