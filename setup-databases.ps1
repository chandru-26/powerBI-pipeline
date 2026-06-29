# Database Setup Script
# This script helps you set up SQL Server and PostgreSQL databases

Write-Host "`n╔════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║  Real-Time Analytics Platform - Database Setup   ║" -ForegroundColor Cyan
Write-Host "╚════════════════════════════════════════════════════╝`n" -ForegroundColor Cyan

# Check if user has local databases or wants to use Docker
Write-Host "Database Setup Options:" -ForegroundColor Yellow
Write-Host "1. Use Docker containers for SQL Server and PostgreSQL (Recommended for testing)"
Write-Host "2. I have local SQL Server and PostgreSQL installed`n"

$choice = Read-Host "Enter your choice (1 or 2)"

if ($choice -eq "1") {
    Write-Host "`nStarting SQL Server and PostgreSQL in Docker..." -ForegroundColor Green

    # Start SQL Server
    Write-Host "`n[1/3] Starting SQL Server container..." -ForegroundColor Yellow
    docker-compose up -d sqlserver

    # Start PostgreSQL
    Write-Host "[2/3] Starting PostgreSQL container..." -ForegroundColor Yellow
    docker-compose up -d postgres

    # Wait for containers to be ready
    Write-Host "[3/3] Waiting for databases to initialize (30 seconds)..." -ForegroundColor Yellow
    Start-Sleep -Seconds 30

    Write-Host "`nℹ️  Docker Database Connection Details:" -ForegroundColor Cyan
    Write-Host "   SQL Server:" -ForegroundColor White
    Write-Host "      Server: localhost,1433"
    Write-Host "      Database: SourceDB (auto-created by init.sql)"
    Write-Host "      Username: sa"
    Write-Host "      Password: YourStrong@Passw0rd`n"

    Write-Host "   PostgreSQL:" -ForegroundColor White
    Write-Host "      Server: localhost:5432"
    Write-Host "      Database: analytics_db"
    Write-Host "      Username: analytics_user"
    Write-Host "      Password: analytics_pass`n"

    Write-Host "✅ Docker databases are running!" -ForegroundColor Green
    Write-Host "   The init.sql scripts will run automatically on first start.`n"

} elseif ($choice -eq "2") {
    Write-Host "`nUsing local database installations..." -ForegroundColor Green

    # SQL Server setup
    Write-Host "`n[1/2] SQL Server Setup" -ForegroundColor Yellow
    Write-Host "Please run the following command in PowerShell:" -ForegroundColor White
    Write-Host "   sqlcmd -S localhost -U sa -i `"C:\powerbi work\sql_server\init.sql`"`n" -ForegroundColor Cyan

    $sqlDone = Read-Host "Press Enter after SQL Server is set up..."

    # PostgreSQL setup
    Write-Host "`n[2/2] PostgreSQL Setup" -ForegroundColor Yellow
    Write-Host "Please run the following commands:" -ForegroundColor White
    Write-Host "   psql -U postgres -c `"CREATE DATABASE analytics_db;`"" -ForegroundColor Cyan
    Write-Host "   psql -U postgres -d analytics_db -f `"C:\powerbi work\postgres\init.sql`"`n" -ForegroundColor Cyan

    $pgDone = Read-Host "Press Enter after PostgreSQL is set up..."

    Write-Host "`n⚠️  Important: Update database credentials in producer/main.py" -ForegroundColor Yellow
    Write-Host "   Edit line 12 with your SQL Server connection details`n"
}

# Display next steps
Write-Host "`n╔════════════════════════════════════════════════════╗" -ForegroundColor Green
Write-Host "║              Setup Complete!                      ║" -ForegroundColor Green
Write-Host "╚════════════════════════════════════════════════════╝`n" -ForegroundColor Green

Write-Host "Next Steps:" -ForegroundColor Cyan
Write-Host "1. Producer and Consumer are already running in the background"
Write-Host "2. Check Kafka UI at: http://localhost:8080"
Write-Host "3. Test the pipeline by inserting data into SQL Server:"
Write-Host "   USE SourceDB;"
Write-Host "   INSERT INTO Customers (FirstName, LastName, Email)"
Write-Host "   VALUES ('Test', 'User', 'test@example.com');`n"

Write-Host "4. Monitor the staging folder:"
Write-Host "   Get-ChildItem 'C:\powerbi work\pentaho\staging'`n" -ForegroundColor Cyan

Write-Host "5. Connect Power BI to PostgreSQL (localhost:5432, analytics_db)`n"

Write-Host "For detailed status, see: C:\powerbi work\RUNNING_STATUS.md`n" -ForegroundColor Yellow

