# ==============================================================================
# TEST POWER BI CONNECTION READINESS
# ==============================================================================

Write-Host ""
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "   POWER BI CONNECTION TEST" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

$allGood = $true

# ==============================================================================
# 1. CHECK DOCKER
# ==============================================================================
Write-Host "[1/7] Checking Docker..." -ForegroundColor Yellow

try {
    $dockerVersion = docker --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  OK - Docker is installed: $dockerVersion" -ForegroundColor Green
    } else {
        Write-Host "  ERROR - Docker is not running!" -ForegroundColor Red
        $allGood = $false
    }
} catch {
    Write-Host "  ERROR - Docker not found!" -ForegroundColor Red
    $allGood = $false
}

Write-Host ""

# ==============================================================================
# 2. CHECK POSTGRES CONTAINER
# ==============================================================================
Write-Host "[2/7] Checking PostgreSQL Container..." -ForegroundColor Yellow

$container = docker ps --filter "name=postgres_analytics" --format "{{.Names}}" 2>&1

if ($container -eq "postgres_analytics") {
    Write-Host "  OK - Container 'postgres_analytics' is running" -ForegroundColor Green
} else {
    Write-Host "  ERROR - Container not running!" -ForegroundColor Red
    Write-Host "  Start it with: docker start postgres_analytics" -ForegroundColor Yellow
    $allGood = $false
}

Write-Host ""

# ==============================================================================
# 3. CHECK DATABASE EXISTS
# ==============================================================================
Write-Host "[3/7] Checking Database 'analytics_db'..." -ForegroundColor Yellow

$dbCheck = docker exec postgres_analytics psql -U analytics_user -d postgres -t -c "SELECT 1 FROM pg_database WHERE datname='analytics_db';" 2>&1

if ($dbCheck -match "1") {
    Write-Host "  OK - Database 'analytics_db' exists" -ForegroundColor Green
} else {
    Write-Host "  ERROR - Database 'analytics_db' NOT FOUND!" -ForegroundColor Red
    $allGood = $false
}

Write-Host ""

# ==============================================================================
# 4. CHECK TABLE EXISTS
# ==============================================================================
Write-Host "[4/7] Checking Table 'edi_error_analytics'..." -ForegroundColor Yellow

$tableCheck = docker exec postgres_analytics psql -U analytics_user -d analytics_db -t -c "SELECT 1 FROM information_schema.tables WHERE table_name='edi_error_analytics';" 2>&1

if ($tableCheck -match "1") {
    Write-Host "  OK - Table 'edi_error_analytics' exists" -ForegroundColor Green
} else {
    Write-Host "  WARNING - Table not found!" -ForegroundColor Yellow
    $allGood = $false
}

Write-Host ""

# ==============================================================================
# 5. CHECK VIEW EXISTS
# ==============================================================================
Write-Host "[5/7] Checking View 'vw_edi_error_summary'..." -ForegroundColor Yellow

$viewCheck = docker exec postgres_analytics psql -U analytics_user -d analytics_db -t -c "SELECT 1 FROM information_schema.views WHERE table_name='vw_edi_error_summary';" 2>&1

if ($viewCheck -match "1") {
    Write-Host "  OK - View 'vw_edi_error_summary' exists" -ForegroundColor Green
} else {
    Write-Host "  WARNING - View not found!" -ForegroundColor Yellow
}

Write-Host ""

# ==============================================================================
# 6. CHECK DATA
# ==============================================================================
Write-Host "[6/7] Checking Data..." -ForegroundColor Yellow

$dataCount = docker exec postgres_analytics psql -U analytics_user -d analytics_db -t -c "SELECT COUNT(*) FROM edi_error_analytics;" 2>&1

if ($dataCount -match "\d+") {
    $count = ($dataCount -replace '\s','')
    Write-Host "  OK - Table has $count records" -ForegroundColor Green

    if ($count -eq "0") {
        Write-Host "  INFO - No data yet. Run insert-test-data-postgres.sql to add test data" -ForegroundColor Cyan
    }
} else {
    Write-Host "  WARNING - Could not count records" -ForegroundColor Yellow
}

Write-Host ""

# ==============================================================================
# 7. TEST AUTHENTICATION
# ==============================================================================
Write-Host "[7/7] Testing Authentication..." -ForegroundColor Yellow

$authTest = docker exec -e PGPASSWORD='analytics_pass' postgres_analytics psql -h 127.0.0.1 -U analytics_user -d analytics_db -c "SELECT 'SUCCESS' as auth_test;" 2>&1

if ($authTest -match "SUCCESS") {
    Write-Host "  OK - Password authentication works!" -ForegroundColor Green
} else {
    Write-Host "  WARNING - Authentication may have issues" -ForegroundColor Yellow
    Write-Host "  Run: docker exec postgres_analytics psql -U analytics_user -d postgres -c \"ALTER USER analytics_user WITH PASSWORD 'analytics_pass';\"" -ForegroundColor Cyan
}

Write-Host ""

# ==============================================================================
# SUMMARY
# ==============================================================================
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "   CONNECTION DETAILS FOR POWER BI" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Use these EXACT values in Power BI Desktop:" -ForegroundColor Yellow
Write-Host ""
Write-Host "  Server:     " -NoNewline -ForegroundColor White
Write-Host "localhost" -ForegroundColor Cyan
Write-Host "  Database:   " -NoNewline -ForegroundColor White
Write-Host "analytics_db" -ForegroundColor Cyan
Write-Host "  Port:       " -NoNewline -ForegroundColor White
Write-Host "5432" -ForegroundColor Cyan
Write-Host "  " -ForegroundColor White
Write-Host "  Auth Type:  " -NoNewline -ForegroundColor White
Write-Host "Database" -ForegroundColor Cyan
Write-Host "  Username:   " -NoNewline -ForegroundColor White
Write-Host "analytics_user" -ForegroundColor Cyan
Write-Host "  Password:   " -NoNewline -ForegroundColor White
Write-Host "analytics_pass" -ForegroundColor Cyan
Write-Host ""
Write-Host "  Recommended:" -ForegroundColor White
Write-Host "  Select:     " -NoNewline -ForegroundColor White
Write-Host "vw_edi_error_summary" -ForegroundColor Green
Write-Host ""

Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

if ($allGood) {
    Write-Host "✅ ALL CHECKS PASSED - Ready for Power BI connection!" -ForegroundColor Green
} else {
    Write-Host "⚠️  SOME CHECKS FAILED - Please fix issues above before connecting Power BI" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Next Steps:" -ForegroundColor Yellow
Write-Host "1. Open Power BI Desktop" -ForegroundColor White
Write-Host "2. Get Data -> PostgreSQL Database" -ForegroundColor White
Write-Host "3. Enter connection details above" -ForegroundColor White
Write-Host "4. Select 'vw_edi_error_summary'" -ForegroundColor White
Write-Host "5. Click Load" -ForegroundColor White
Write-Host ""

Write-Host "For detailed troubleshooting, see:" -ForegroundColor Cyan
Write-Host "  FIX_POWERBI_CONNECTION_ERROR.md" -ForegroundColor White
Write-Host ""

