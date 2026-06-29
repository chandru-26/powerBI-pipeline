# ==============================================================================
# QUICK FIX FOR POWER BI DUPLICATE GKEY ERROR
# ==============================================================================

Write-Host ""
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "   POWER BI FIX: Duplicate gkey Error Resolution" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

# ==============================================================================
# 1. VERIFY POSTGRESQL DATA
# ==============================================================================
Write-Host "[1/3] Checking PostgreSQL Data..." -ForegroundColor Yellow
Write-Host ""

$result = docker exec postgres_analytics psql -U analytics_user -d analytics_db -c "SELECT COUNT(*) as total, COUNT(DISTINCT id) as unique_ids, COUNT(DISTINCT gkey) as unique_gkeys FROM edi_error_analytics;" 2>&1

if ($LASTEXITCODE -eq 0) {
    $result | Write-Host
    Write-Host "OK - Data exists in PostgreSQL" -ForegroundColor Green
} else {
    Write-Host "WARNING - Could not query PostgreSQL" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Sample data (showing duplicate gkeys - THIS IS NORMAL):" -ForegroundColor Cyan
docker exec postgres_analytics psql -U analytics_user -d analytics_db -c "SELECT id, gkey, msg_key, severity FROM edi_error_analytics ORDER BY id LIMIT 10;" 2>&1 | Write-Host

Write-Host ""

# ==============================================================================
# 2. CHECK FOR DUPLICATE GKEYS
# ==============================================================================
Write-Host "[2/3] Analyzing gkey Distribution..." -ForegroundColor Yellow
Write-Host ""

Write-Host "Duplicate gkeys (THIS IS EXPECTED - NOT AN ERROR):" -ForegroundColor Cyan
docker exec postgres_analytics psql -U analytics_user -d analytics_db -c "SELECT gkey, COUNT(*) as count FROM edi_error_analytics GROUP BY gkey ORDER BY count DESC, gkey;" 2>&1 | Write-Host

Write-Host ""

# ==============================================================================
# 3. POWER BI INSTRUCTIONS
# ==============================================================================
Write-Host "[3/3] Power BI Fix Instructions" -ForegroundColor Yellow
Write-Host ""

Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "   THE PROBLEM" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Power BI thinks 'gkey' is a primary key, but it's NOT!" -ForegroundColor Red
Write-Host "- The PRIMARY KEY is: id (unique, auto-increment)" -ForegroundColor White
Write-Host "- The gkey column CAN have duplicates (business key)" -ForegroundColor White
Write-Host ""

Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "   THE SOLUTION (Choose ONE)" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "OPTION 1: RECOMMENDED - Use the VIEW" -ForegroundColor Green
Write-Host ""
Write-Host "1. Open Power BI Desktop" -ForegroundColor White
Write-Host "2. Delete existing 'edi_error_analytics' table:" -ForegroundColor White
Write-Host "   - Go to Model view" -ForegroundColor Gray
Write-Host "   - Right-click table -> Delete" -ForegroundColor Gray
Write-Host ""
Write-Host "3. Get Data -> PostgreSQL Database" -ForegroundColor White
Write-Host "   Server: localhost" -ForegroundColor Cyan
Write-Host "   Database: analytics_db" -ForegroundColor Cyan
Write-Host "   Username: analytics_user" -ForegroundColor Cyan
Write-Host "   Password: analytics_pass" -ForegroundColor Cyan
Write-Host ""
Write-Host "4. SELECT ONLY: vw_edi_error_summary" -ForegroundColor Yellow
Write-Host "   (Do NOT select edi_error_analytics)" -ForegroundColor Yellow
Write-Host ""
Write-Host "5. Click Load" -ForegroundColor White
Write-Host ""
Write-Host "6. Click Refresh - Should work without errors!" -ForegroundColor Green
Write-Host ""

Write-Host "---" -ForegroundColor Gray
Write-Host ""

Write-Host "OPTION 2: Fix Existing Connection" -ForegroundColor Yellow
Write-Host ""
Write-Host "1. Open Power BI Desktop" -ForegroundColor White
Write-Host "2. Click 'Transform Data'" -ForegroundColor White
Write-Host "3. Select 'edi_error_analytics' in left pane" -ForegroundColor White
Write-Host "4. Click 'Advanced Editor'" -ForegroundColor White
Write-Host "5. Remove any lines about keys or relationships" -ForegroundColor White
Write-Host "6. Click 'Done' -> 'Close & Apply'" -ForegroundColor White
Write-Host "7. In Model view, delete any relationships using gkey" -ForegroundColor White
Write-Host "8. Click Refresh" -ForegroundColor White
Write-Host ""

Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "   TEST YOUR FIX" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "After fixing Power BI, create a simple TABLE visual:" -ForegroundColor Yellow
Write-Host ""
Write-Host "Columns to show:" -ForegroundColor White
Write-Host "  - id" -ForegroundColor Cyan
Write-Host "  - gkey" -ForegroundColor Cyan
Write-Host "  - error_code (or msg_key)" -ForegroundColor Cyan
Write-Host "  - severity" -ForegroundColor Cyan
Write-Host ""
Write-Host "You should see 5 rows with some duplicate gkey values:" -ForegroundColor White
Write-Host "  - gkey 55 appears 2 times" -ForegroundColor Gray
Write-Host "  - gkey 248 appears 2 times" -ForegroundColor Gray
Write-Host "  - gkey 350 appears 1 time" -ForegroundColor Gray
Write-Host ""
Write-Host "THIS IS CORRECT AND EXPECTED!" -ForegroundColor Green
Write-Host ""

Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host "   DETAILED GUIDE" -ForegroundColor Cyan
Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "For detailed instructions, see:" -ForegroundColor Yellow
Write-Host "  FIX_POWERBI_DUPLICATE_GKEY_ERROR.md" -ForegroundColor Cyan
Write-Host ""

Write-Host "================================================================================" -ForegroundColor Cyan
Write-Host ""

