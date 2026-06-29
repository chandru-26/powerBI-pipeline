# 📝 COMPLETE FILE CHANGE GUIDE - SQL Server VM

## ✅ FILES YOU NEED TO CHANGE

When moving from `localhost` to your VM SQL Server, change these files:

---

## 🔥 MANDATORY FILE (Must Change)

### 1. **`producer\main.py`** ⭐ MOST IMPORTANT

**Line 12:**

**From:**
```python
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=localhost;DATABASE=N4Universal;Trusted_Connection=yes;TrustServerCertificate=yes;'
```

**To:**
```python
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=YOUR_VM_IP;DATABASE=N4Universal;UID=sa;PWD=YOUR_PASSWORD;TrustServerCertificate=yes;'
```

**Example:**
```python
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=192.168.1.100;DATABASE=N4Universal;UID=sa;PWD=SecurePass2026!;TrustServerCertificate=yes;'
```

---

## 🧪 OPTIONAL FILES (For Testing Only)

These are **only needed if you use the test scripts**:

### 2. **`test-full-pipeline.ps1`** (Optional)

**Line 95:**

**From:**
```powershell
$result = sqlcmd -S localhost -U sa -P "YourStrong@Passw0rd" -Q $sqlInsert -h -1 2>&1
```

**To:**
```powershell
$result = sqlcmd -S YOUR_VM_IP -U sa -P "YOUR_PASSWORD" -Q $sqlInsert -h -1 2>&1
```

**Example:**
```powershell
$result = sqlcmd -S 192.168.1.100 -U sa -P "SecurePass2026!" -Q $sqlInsert -h -1 2>&1
```

---

### 3. **`verify-pipeline-to-powerbi.ps1`** (Optional)

**Line 49:**

**From:**
```powershell
sqlcmd -S localhost -U sa -P "YourStrong@Passw0rd" -Q $sqlQuery -s "|" -W -h -1 2>&1 | Write-Host
```

**To:**
```powershell
sqlcmd -S YOUR_VM_IP -U sa -P "YOUR_PASSWORD" -Q $sqlQuery -s "|" -W -h -1 2>&1 | Write-Host
```

---

## 📋 SUMMARY TABLE

| File | Line | Change What | Required? |
|------|------|-------------|-----------|
| `producer\main.py` | 12 | `SERVER=localhost` → `SERVER=YOUR_VM_IP;UID=sa;PWD=...` | ✅ YES |
| `test-full-pipeline.ps1` | 95 | `-S localhost` → `-S YOUR_VM_IP` | ⚠️ If you test |
| `verify-pipeline-to-powerbi.ps1` | 49 | `-S localhost` → `-S YOUR_VM_IP` | ⚠️ If you test |

---

## 🎯 QUICK ACTION PLAN

### Step 1: Must Do (Producer)
```powershell
# Edit this file
notepad "C:\powerbi work\producer\main.py"

# Change line 12
# From: SERVER=localhost;Trusted_Connection=yes
# To:   SERVER=192.168.1.100;UID=sa;PWD=YourPassword
```

### Step 2: Optional (Test Scripts)

**Only if you use test scripts:**

```powershell
# Edit test script
notepad "C:\powerbi work\test-full-pipeline.ps1"

# Change line 95
# From: -S localhost -P "YourStrong@Passw0rd"
# To:   -S 192.168.1.100 -P "YourActualPassword"
```

---

## 🔧 REAL EXAMPLE

### Your VM Details:
```
VM IP:       192.168.10.50
SQL User:    sa
SQL Pass:    MySecure2026!
Database:    N4Universal
Port:        1433 (default)
```

### File 1: `producer\main.py` (Line 12)
```python
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=192.168.10.50;DATABASE=N4Universal;UID=sa;PWD=MySecure2026!;TrustServerCertificate=yes;'
```

### File 2: `test-full-pipeline.ps1` (Line 95)
```powershell
$result = sqlcmd -S 192.168.10.50 -U sa -P "MySecure2026!" -Q $sqlInsert -h -1 2>&1
```

### File 3: `verify-pipeline-to-powerbi.ps1` (Line 49)
```powershell
sqlcmd -S 192.168.10.50 -U sa -P "MySecure2026!" -Q $sqlQuery -s "|" -W -h -1 2>&1 | Write-Host
```

---

## ✅ VERIFICATION

After changing, test the connection:

```powershell
# Test from Python (Producer)
cd "C:\powerbi work\producer"
python -c "import pyodbc; conn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER=192.168.10.50;DATABASE=N4Universal;UID=sa;PWD=MySecure2026!;TrustServerCertificate=yes;'); print('✓ Connected!'); conn.close()"

# Test from sqlcmd (PowerShell)
sqlcmd -S 192.168.10.50 -U sa -P "MySecure2026!" -Q "SELECT @@VERSION"
```

**If both work, you're ready!**

---

## 🚨 COMMON MISTAKES

### ❌ Wrong: Forgot to change authentication
```python
# This won't work with remote VM!
SERVER=192.168.1.100;Trusted_Connection=yes
```

### ✅ Right: Use SQL Authentication
```python
# This works with remote VM
SERVER=192.168.1.100;UID=sa;PWD=YourPassword
```

---

### ❌ Wrong: Forgot port number (if custom)
```python
SERVER=192.168.1.100;UID=sa;PWD=Pass
```

### ✅ Right: Include port if not 1433
```python
SERVER=192.168.1.100,1434;UID=sa;PWD=Pass
```

---

## 🎯 YOU ONLY NEED TO CHANGE 1 FILE!

**For the pipeline to work:**
- ✅ Change: `producer\main.py` (Line 12)
- ❌ Don't need to change: Consumer, PostgreSQL, Kafka, Power BI

**Everything else stays the same!**

---

## 📞 WHAT STAYS THE SAME

These don't need to change:

✅ PostgreSQL connection (still localhost)
✅ Kafka connection (still localhost)  
✅ Consumer script (no changes)
✅ Power BI connection (still localhost to PostgreSQL)
✅ Docker configuration (no changes)

**Only the Producer needs to know where SQL Server is!**

---

## 🔥 CHECKLIST

After changing files:

- [ ] Changed `producer\main.py` line 12
- [ ] Changed test scripts (if you use them)
- [ ] Tested Python connection to VM
- [ ] Tested sqlcmd connection to VM
- [ ] Restarted Producer
- [ ] Verified Producer logs show connection
- [ ] Tested pipeline end-to-end

---

**Need the exact connection string for your VM? Tell me:**
1. VM IP address
2. SQL Server port (if not 1433)
3. Database name (if not N4Universal)

**And I'll give you the exact code to paste!** 🚀

