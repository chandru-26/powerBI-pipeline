# ✅ LOCAL POSTGRESQL n4_analytics - POWER BI CONNECTION GUIDE

## 🎯 YOU'RE NOW USING LOCAL POSTGRESQL!

Your setup has been updated to use:
- ❌ NOT Docker container (postgres_analytics/analytics_db)
- ✅ **Local PostgreSQL** (n4_analytics database)

---

## 📊 DATABASE STATUS

✅ **Database:** n4_analytics (LOCAL PostgreSQL 18)
✅ **Table:** edi_error_analytics (13 records)
✅ **View:** vw_edi_error_summary (ready for Power BI)
✅ **Service:** postgresql-x64-18 (Running)

---

## 🚀 POWER BI CONNECTION (Copy These Values)

```
Server:     localhost
Database:   n4_analytics
Port:       5432

Username:   postgres
Password:   root

SELECT:     vw_edi_error_summary
```

---

## 📝 STEP-BY-STEP CONNECTION

### 1. Open Power BI Desktop

### 2. Get Data
- Click: **Get Data** → **More...**
- Search: **PostgreSQL**
- Select: **PostgreSQL database**
- Click: **Connect**

### 3. Enter Connection Details
```
Server:   localhost
Database: n4_analytics
```
Click **OK**

### 4. Authentication
- Select: **Database**
- Username: `postgres`
- Password: `root`
- Click: **Connect**

### 5. Select Data Source
In Navigator:
- Expand **public** schema
- ✅ **Check:** `vw_edi_error_summary`
- ❌ **Uncheck:** `edi_error_analytics` (to avoid duplicate gkey errors)
- Click: **Load**

### 6. Done!
You should see 13 records loaded into Power BI

---

## 📊 YOUR DATA

Sample records in n4_analytics:

| ID | gkey | Error Code          | Severity |
|----|------|---------------------|----------|
| 1  | 248  | TEST_CDC_ERROR      | ERROR    |
| 2  | 249  | INVALID_FORMAT      | WARNING  |
| 3  | 250  | CONNECTION_TIMEOUT  | ERROR    |
| 4  | 247  | TRADING_PARTNER_ERR | ERROR    |
| 5  | 246  | SUCCESS             | INFO     |
| ... (13 total records)

**Note:** gkey values may have duplicates - this is NORMAL!

---

## 🔄 CONSUMER CONFIGURATION UPDATED

The consumer (`consumer\main_postgres.py`) now writes to:
```python
Database: n4_analytics (local PostgreSQL)
User: postgres
Password: root
```

To start the consumer:
```powershell
cd "C:\powerbi work\consumer"
python main_postgres.py
```

It will now insert data into your **local n4_analytics** database!

---

## ✅ VERIFY LOCAL DATABASE

Run this to check your data:

```powershell
python -c "import psycopg2; conn = psycopg2.connect(host='localhost', database='n4_analytics', user='postgres', password='root'); cursor = conn.cursor(); cursor.execute('SELECT COUNT(*) FROM edi_error_analytics;'); print(f'Total records: {cursor.fetchone()[0]}'); cursor.close(); conn.close()"
```

---

## 🔍 TROUBLESHOOTING

### Error: "database n4_analytics does not exist"

**Check service:**
```powershell
Get-Service postgresql-x64-18
```

Should show: **Running**

If not:
```powershell
Start-Service postgresql-x64-18
```

### Error: "password authentication failed"

The password is: `root`

If you changed it, update:
- File: `consumer\main_postgres.py`
- Line: `'password': 'root'` → Change to your password

### Error: "could not connect to server"

**Check PostgreSQL is listening:**
1. Open pgAdmin 4
2. Connect to local PostgreSQL
3. Check if n4_analytics database is there

Or restart the service:
```powershell
Restart-Service postgresql-x64-18
```

---

## 📈 RECOMMENDED POWER BI VISUALS

After connecting, create these visuals:

### 1. Card - Total Errors
```
Field: id (Count)
Should show: 13
```

### 2. Pie Chart - By Severity
```
Legend: severity
Values: id (Count)
```

### 3. Table - Recent Errors
```
Columns: error_date, error_code, severity, error_message
Sort by: error_date (Descending)
```

### 4. Bar Chart - Top Error Codes
```
Axis: error_code
Values: id (Count)
Sort by: Count (Descending)
```

### 5. Line Chart - Errors Over Time
```
Axis: error_date_only (by day)
Values: id (Count)
Legend: severity
```

---

## 🎯 KEY DIFFERENCES FROM DOCKER SETUP

| Aspect | Docker | Local PostgreSQL |
|--------|--------|------------------|
| Database | analytics_db | **n4_analytics** |
| User | analytics_user | **postgres** |
| Password | analytics_pass | **root** |
| Port | 5432 | 5432 (same) |
| Service | Docker container | Windows Service |

---

## 🔄 TO SWITCH BACK TO DOCKER

If you want to use Docker again:

1. Edit `consumer\main_postgres.py`:
```python
PG_CONFIG = {
    'host': '127.0.0.1',
    'database': 'analytics_db',
    'user': 'analytics_user',
    'password': 'analytics_pass'
}
```

2. Power BI connection:
```
Server: localhost
Database: analytics_db
Username: analytics_user  
Password: analytics_pass
```

---

## 📁 FILES UPDATED

✅ `consumer\main_postgres.py` - Now points to local n4_analytics
✅ Table & View created in local database
✅ Test data verified (13 records)

---

## 🆘 QUICK TEST

Verify everything is ready:

```powershell
# Test connection
python test_local_postgres.py

# Setup/verify tables
python setup_local_n4_analytics.py

# See your data
python -c "import psycopg2; conn = psycopg2.connect(host='localhost', database='n4_analytics', user='postgres', password='root'); cursor = conn.cursor(); cursor.execute('SELECT id, gkey, msg_key, severity FROM edi_error_analytics ORDER BY id DESC LIMIT 5;'); print('Recent records:'); for row in cursor.fetchall(): print(f'  ID:{row[0]} gkey:{row[1]} {row[2]} ({row[3]})'); cursor.close(); conn.close()"
```

---

## ✅ YOU'RE ALL SET!

**Your local PostgreSQL n4_analytics database is ready for Power BI!**

Connection details:
```
Server:   localhost
Database: n4_analytics
Username: postgres
Password: root
Table:    vw_edi_error_summary
```

**Open Power BI Desktop and connect now!** 🚀

---

**Pro Tip:** Bookmark this file for future reference when connecting Power BI or troubleshooting issues.

