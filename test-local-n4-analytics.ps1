# ==============================================================================
# VERIFY LOCAL POSTGRESQL n4_analytics FOR POWER BI
# ==============================================================================

Write-Host ""
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "   LOCAL POSTGRESQL n4_analytics - CONNECTION TEST" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

# Check PostgreSQL service
Write-Host "[1/5] Checking PostgreSQL Service..." -ForegroundColor Yellow
$service = Get-Service -Name "postgresql-x64-18" -ErrorAction SilentlyContinue

if ($service -and $service.Status -eq "Running") {
    Write-Host "  OK - PostgreSQL service is running" -ForegroundColor Green
} else {
    Write-Host "  WARNING - PostgreSQL service not found or not running" -ForegroundColor Red
    Write-Host "  Run: Start-Service postgresql-x64-18" -ForegroundColor Yellow
}

Write-Host ""

# Test database connection
Write-Host "[2/5] Testing Database Connection..." -ForegroundColor Yellow

$testScript = @"
import psycopg2
try:
    conn = psycopg2.connect(
        host='localhost',
        database='n4_analytics',
        user='postgres',
        password='root',
        port=5432
    )
    cursor = conn.cursor()
    cursor.execute('SELECT current_database(), version();')
    db, version = cursor.fetchone()
    print(f'OK|{db}|{version[:30]}')
    cursor.close()
    conn.close()
except Exception as e:
    print(f'ERROR|{str(e)[:100]}')
"@

$result = python -c $testScript 2>&1

if ($result -match "^OK") {
    $parts = $result -split '\|'
    Write-Host "  OK - Connected to database: $($parts[1])" -ForegroundColor Green
    Write-Host "  PostgreSQL version: $($parts[2])" -ForegroundColor Cyan
} else {
    Write-Host "  ERROR - Cannot connect to database" -ForegroundColor Red
    Write-Host "  $result" -ForegroundColor Yellow
}

Write-Host ""

# Check table exists
Write-Host "[3/5] Checking Table 'edi_error_analytics'..." -ForegroundColor Yellow

$tableCheck = @"
import psycopg2
try:
    conn = psycopg2.connect(host='localhost', database='n4_analytics', user='postgres', password='root')
    cursor = conn.cursor()
    cursor.execute('SELECT COUNT(*) FROM edi_error_analytics;')
    count = cursor.fetchone()[0]
    print(f'OK|{count}')
    cursor.close()
    conn.close()
except Exception as e:
    print(f'ERROR|{str(e)[:100]}')
"@

$tableResult = python -c $tableCheck 2>&1

if ($tableResult -match "^OK") {
    $count = ($tableResult -split '\|')[1]
    Write-Host "  OK - Table exists with $count records" -ForegroundColor Green
} else {
    Write-Host "  WARNING - Table not found or error" -ForegroundColor Yellow
    Write-Host "  Run: python setup_local_n4_analytics.py" -ForegroundColor Cyan
}

Write-Host ""

# Check view exists
Write-Host "[4/5] Checking View 'vw_edi_error_summary'..." -ForegroundColor Yellow

$viewCheck = @"
import psycopg2
try:
    conn = psycopg2.connect(host='localhost', database='n4_analytics', user='postgres', password='root')
    cursor = conn.cursor()
    cursor.execute('SELECT COUNT(*) FROM vw_edi_error_summary;')
    count = cursor.fetchone()[0]
    print(f'OK|{count}')
    cursor.close()
    conn.close()
except Exception as e:
    print(f'ERROR|{str(e)[:100]}')
"@

$viewResult = python -c $viewCheck 2>&1

if ($viewResult -match "^OK") {
    $count = ($viewResult -split '\|')[1]
    Write-Host "  OK - View exists with $count records" -ForegroundColor Green
} else {
    Write-Host "  WARNING - View not found" -ForegroundColor Yellow
    Write-Host "  Run: python setup_local_n4_analytics.py" -ForegroundColor Cyan
}

Write-Host ""

# Show sample data
Write-Host "[5/5] Sample Data..." -ForegroundColor Yellow

$sampleData = @"
import psycopg2
try:
    conn = psycopg2.connect(host='localhost', database='n4_analytics', user='postgres', password='root')
    cursor = conn.cursor()
    cursor.execute('SELECT id, gkey, msg_key, severity FROM edi_error_analytics ORDER BY id DESC LIMIT 5;')
    rows = cursor.fetchall()
    for row in rows:
        print(f'  {row[0]:>3} | {str(row[1]):>4} | {row[2]:<25} | {row[3]}')
    cursor.close()
    conn.close()
except Exception as e:
    print(f'ERROR: {str(e)[:100]}')
"@

Write-Host ""
Write-Host "  Recent records:" -ForegroundColor Cyan
python -c $sampleData 2>&1 | Write-Host

Write-Host ""

# Display connection info
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "   POWER BI CONNECTION DETAILS" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Use these values in Power BI Desktop:" -ForegroundColor Yellow
Write-Host ""
Write-Host "  Server:     " -NoNewline -ForegroundColor White
Write-Host "localhost" -ForegroundColor Green
Write-Host "  Database:   " -NoNewline -ForegroundColor White
Write-Host "n4_analytics" -ForegroundColor Green
Write-Host "  Port:       " -NoNewline -ForegroundColor White
Write-Host "5432" -ForegroundColor Green
Write-Host ""
Write-Host "  Auth Type:  " -NoNewline -ForegroundColor White
Write-Host "Database" -ForegroundColor Green
Write-Host "  Username:   " -NoNewline -ForegroundColor White
Write-Host "postgres" -ForegroundColor Green
Write-Host "  Password:   " -NoNewline -ForegroundColor White
Write-Host "root" -ForegroundColor Green
Write-Host ""
Write-Host "  Recommended:" -ForegroundColor White
Write-Host "  Select:     " -NoNewline -ForegroundColor White
Write-Host "vw_edi_error_summary" -ForegroundColor Green
Write-Host ""

Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Next Steps:" -ForegroundColor Yellow
Write-Host "1. Open Power BI Desktop" -ForegroundColor White
Write-Host "2. Get Data -> PostgreSQL Database" -ForegroundColor White
Write-Host "3. Enter connection details above" -ForegroundColor White
Write-Host "4. Select 'vw_edi_error_summary'" -ForegroundColor White
Write-Host "5. Click Load" -ForegroundColor White
Write-Host ""

Write-Host "For detailed guide, see:" -ForegroundColor Cyan
Write-Host "  LOCAL_POSTGRES_POWERBI_GUIDE.md" -ForegroundColor White
Write-Host ""

