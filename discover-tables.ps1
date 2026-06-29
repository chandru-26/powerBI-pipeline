# N4Universal Database Discovery and CDC Setup Helper
# This script helps you discover tables and configure CDC for your database

Write-Host "`n=== N4Universal Database - CDC Setup Helper ===" -ForegroundColor Cyan
Write-Host ""

# Test database connection
Write-Host "[1/4] Testing connection to N4Universal database..." -ForegroundColor Yellow

$connectionString = "Server=localhost;Database=N4Universal;User Id=sa;Password=Aimon@200;TrustServerCertificate=True;"

try {
    Add-Type -AssemblyName "System.Data.SqlClient"
    $connection = New-Object System.Data.SqlClient.SqlConnection($connectionString)
    $connection.Open()
    Write-Host "   [OK] Successfully connected to N4Universal!" -ForegroundColor Green

    # Get list of tables
    Write-Host "`n[2/4] Discovering tables in N4Universal..." -ForegroundColor Yellow
    $query = @"
SELECT
    SCHEMA_NAME(schema_id) AS SchemaName,
    name AS TableName,
    CASE WHEN is_tracked_by_cdc = 1 THEN 'YES' ELSE 'NO' END AS CDC_Enabled
FROM sys.tables
WHERE is_ms_shipped = 0
ORDER BY SCHEMA_NAME(schema_id), name;
"@

    $command = $connection.CreateCommand()
    $command.CommandText = $query
    $adapter = New-Object System.Data.SqlClient.SqlDataAdapter($command)
    $dataset = New-Object System.Data.DataSet
    $adapter.Fill($dataset) | Out-Null

    $tables = $dataset.Tables[0]

    Write-Host "`n   Found $($tables.Rows.Count) tables:" -ForegroundColor White
    Write-Host "   ================================================" -ForegroundColor Gray
    Write-Host ("   {0,-30} {1,-15} {2}" -f "Table Name", "Schema", "CDC Enabled") -ForegroundColor Cyan
    Write-Host "   ================================================" -ForegroundColor Gray

    foreach ($row in $tables.Rows) {
        $color = if ($row.CDC_Enabled -eq 'YES') { 'Green' } else { 'Yellow' }
        Write-Host ("   {0,-30} {1,-15} {2}" -f $row.TableName, $row.SchemaName, $row.CDC_Enabled) -ForegroundColor $color
    }

    # Check CDC status
    Write-Host "`n[3/4] Checking CDC status..." -ForegroundColor Yellow
    $cdcQuery = "SELECT is_cdc_enabled FROM sys.databases WHERE name = 'N4Universal';"
    $command.CommandText = $cdcQuery
    $cdcEnabled = $command.ExecuteScalar()

    if ($cdcEnabled -eq 1) {
        Write-Host "   [OK] CDC is ENABLED on N4Universal database" -ForegroundColor Green
    } else {
        Write-Host "   [!] CDC is NOT enabled on N4Universal database" -ForegroundColor Red
        Write-Host "   Run the SQL script: enable-cdc-n4universal.sql" -ForegroundColor Yellow
    }

    # Check SQL Server Agent
    Write-Host "`n[4/4] Checking SQL Server Agent..." -ForegroundColor Yellow
    $agentQuery = @"
SELECT
    CASE
        WHEN dss.[status] = 4 THEN 'Running'
        ELSE 'NOT Running'
    END AS AgentStatus
FROM master.dbo.syssubsystems dss
WHERE dss.subsystem_id = 1;
"@
    $command.CommandText = $agentQuery
    $agentStatus = $command.ExecuteScalar()

    if ($agentStatus -eq 'Running') {
        Write-Host "   [OK] SQL Server Agent is RUNNING" -ForegroundColor Green
    } else {
        Write-Host "   [!] SQL Server Agent is NOT RUNNING!" -ForegroundColor Red
        Write-Host "   CDC requires SQL Server Agent to be running!" -ForegroundColor Yellow
    }

    $connection.Close()

    # Provide next steps
    Write-Host "`n=== Next Steps ===" -ForegroundColor Cyan
    Write-Host ""

    if ($cdcEnabled -ne 1) {
        Write-Host "1. Enable CDC on the database:" -ForegroundColor Yellow
        Write-Host "   sqlcmd -S localhost -U sa -i `"C:\powerbi work\enable-cdc-n4universal.sql`"" -ForegroundColor White
        Write-Host ""
    }

    Write-Host "2. Choose which tables to track for CDC" -ForegroundColor Yellow
    Write-Host "   Edit: C:\powerbi work\enable-cdc-n4universal.sql" -ForegroundColor White
    Write-Host "   Uncomment and modify the table names at the bottom" -ForegroundColor Gray
    Write-Host ""

    Write-Host "3. Update the producer to track your tables:" -ForegroundColor Yellow
    Write-Host "   Edit: C:\powerbi work\producer\main.py" -ForegroundColor White
    Write-Host "   Update the 'tables' dictionary (around line 107)" -ForegroundColor Gray
    Write-Host "   Example:" -ForegroundColor Gray
    Write-Host "   tables = {" -ForegroundColor Gray
    Write-Host "       'YourTable1': 'dbo_YourTable1'," -ForegroundColor Gray
    Write-Host "       'YourTable2': 'dbo_YourTable2'" -ForegroundColor Gray
    Write-Host "   }" -ForegroundColor Gray
    Write-Host ""

    Write-Host "4. Restart the producer to pick up changes" -ForegroundColor Yellow
    Write-Host ""

} catch {
    Write-Host "   [ERROR] Failed to connect to database!" -ForegroundColor Red
    Write-Host "   Error: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Write-Host "   Please check:" -ForegroundColor Yellow
    Write-Host "   - SQL Server is running" -ForegroundColor White
    Write-Host "   - Database name is correct: N4Universal" -ForegroundColor White
    Write-Host "   - Credentials in connection string are correct" -ForegroundColor White
    Write-Host "   - Update password in this script if needed (line 7)" -ForegroundColor White
}

Write-Host ""



