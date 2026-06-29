# 🔧 HOW TO CHANGE SQL SERVER TO YOUR VM

## 📍 FILES TO CHANGE

You need to change **1 main file** to connect to your SQL Server VM:

---

## ✅ FILE TO CHANGE: `producer\main.py`

### **Current Configuration (Line 12):**

```python
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=localhost;DATABASE=N4Universal;Trusted_Connection=yes;TrustServerCertificate=yes;'
```

### **Change To (for your VM):**

You have **3 options** depending on your VM setup:

---

## 🔧 OPTION 1: VM with IP Address (Most Common)

If your SQL Server VM has an IP address like `192.168.1.100`:

```python
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=192.168.1.100;DATABASE=N4Universal;UID=sa;PWD=YourPassword;TrustServerCertificate=yes;'
```

**Replace:**
- `192.168.1.100` → Your VM's IP address
- `YourPassword` → Your SQL Server password

---

## 🔧 OPTION 2: VM with Hostname

If your VM has a hostname like `SQL-VM-01`:

```python
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=SQL-VM-01;DATABASE=N4Universal;UID=sa;PWD=YourPassword;TrustServerCertificate=yes;'
```

**Replace:**
- `SQL-VM-01` → Your VM's hostname
- `YourPassword` → Your SQL Server password

---

## 🔧 OPTION 3: VM with Port Number

If your SQL Server uses a non-standard port (not 1433):

```python
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=192.168.1.100,1434;DATABASE=N4Universal;UID=sa;PWD=YourPassword;TrustServerCertificate=yes;'
```

**Replace:**
- `192.168.1.100` → Your VM's IP
- `1434` → Your SQL Server port
- `YourPassword` → Your SQL Server password

---

## 🔧 OPTION 4: VM with Windows Authentication

If using Windows Auth (same domain):

```python
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=192.168.1.100;DATABASE=N4Universal;Trusted_Connection=yes;TrustServerCertificate=yes;'
```

**Note:** Your Windows account must have access to the VM SQL Server!

---

## 📝 STEP-BY-STEP INSTRUCTIONS

### 1. Find Your VM Details

**You need:**
- ✅ VM IP address or hostname
- ✅ SQL Server username (usually `sa`)
- ✅ SQL Server password
- ✅ Port (if not 1433)

**How to find VM IP:**
On your VM, run:
```powershell
ipconfig
```
Look for "IPv4 Address"

**How to find SQL Server port:**
Default is `1433`. Check SQL Server Configuration Manager if unsure.

---

### 2. Edit the File

**Open file:**
```
C:\powerbi work\producer\main.py
```

**Find line 12:**
```python
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=localhost;DATABASE=N4Universal;Trusted_Connection=yes;TrustServerCertificate=yes;'
```

**Replace with your VM details:**
```python
# Example for VM at 192.168.1.100 with SQL Auth
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=192.168.1.100;DATABASE=N4Universal;UID=sa;PWD=MyStrongPassword123;TrustServerCertificate=yes;'
```

**Save the file!**

---

### 3. Test the Connection

**Run this to test:**

```powershell
cd "C:\powerbi work\producer"
python -c "import pyodbc; conn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER=YOUR_VM_IP;DATABASE=N4Universal;UID=sa;PWD=YOUR_PASSWORD;TrustServerCertificate=yes;'); print('✓ Connected successfully!'); conn.close()"
```

**Replace:**
- `YOUR_VM_IP` → Your VM IP
- `YOUR_PASSWORD` → Your password

**If it works, you'll see:**
```
✓ Connected successfully!
```

---

## 🔥 COMPLETE EXAMPLE

### Before (localhost):
```python
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=localhost;DATABASE=N4Universal;Trusted_Connection=yes;TrustServerCertificate=yes;'
```

### After (VM at 10.0.0.50):
```python
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=10.0.0.50;DATABASE=N4Universal;UID=sa;PWD=SecurePass2026!;TrustServerCertificate=yes;'
```

---

## 🌐 NETWORK REQUIREMENTS

### ✅ Before Using VM SQL Server:

1. **Firewall on VM must allow SQL Server:**
   - Open port 1433 (or your custom port)
   - On VM: Windows Firewall → Inbound Rules → SQL Server

2. **SQL Server must allow remote connections:**
   - On VM: SQL Server Configuration Manager
   - Enable TCP/IP protocol
   - Restart SQL Server service

3. **SQL Server must have SQL Authentication enabled:**
   - On VM: SSMS → Server Properties → Security
   - Select "SQL Server and Windows Authentication mode"
   - Restart SQL Server

4. **Your computer can reach the VM:**
   ```powershell
   # Test network connection
   Test-NetConnection -ComputerName YOUR_VM_IP -Port 1433
   ```

---

## 🛠️ TROUBLESHOOTING

### Error: "Login failed for user"

**Fix:**
1. Check username/password are correct
2. Make sure SQL Authentication is enabled on SQL Server
3. Create/verify the user exists:
   ```sql
   -- On VM SQL Server
   CREATE LOGIN sa WITH PASSWORD = 'YourPassword';
   USE N4Universal;
   CREATE USER sa FOR LOGIN sa;
   EXEC sp_addrolemember 'db_owner', 'sa';
   ```

### Error: "Cannot connect to server"

**Fix:**
1. Check VM IP is correct: `ping YOUR_VM_IP`
2. Check firewall allows port 1433
3. Check SQL Server is running on VM
4. Check TCP/IP is enabled in SQL Server Configuration Manager

### Error: "Driver not found"

**Fix:**
```powershell
# Install ODBC Driver
# Download from: https://docs.microsoft.com/en-us/sql/connect/odbc/download-odbc-driver-for-sql-server
```

---

## 📋 QUICK REFERENCE

### Connection String Components:

| Part | What It Does | Example |
|------|--------------|---------|
| `DRIVER=` | SQL Server driver | `{ODBC Driver 17 for SQL Server}` |
| `SERVER=` | VM IP or hostname | `192.168.1.100` or `SQL-VM` |
| `DATABASE=` | Database name | `N4Universal` |
| `UID=` | Username (SQL Auth) | `sa` |
| `PWD=` | Password (SQL Auth) | `YourPassword` |
| `Trusted_Connection=yes` | Windows Auth | Use instead of UID/PWD |
| `TrustServerCertificate=yes` | Skip SSL verification | Always include |

---

## ✅ AFTER CHANGING

### 1. Save the file
### 2. Restart the Producer:
```powershell
cd "C:\powerbi work\producer"
python main.py
```

### 3. You should see:
```
INFO - Starting CDC Producer for N4Universal database...
INFO - Connected to SQL Server successfully
INFO - Polling for changes every 5 seconds...
```

---

## 🎯 SUMMARY

**File to change:** `producer\main.py` (Line 12)

**Change from:**
```python
SERVER=localhost
```

**Change to:**
```python
SERVER=YOUR_VM_IP;UID=sa;PWD=YOUR_PASSWORD
```

**That's it!** Everything else stays the same!

---

## 📝 EXAMPLE FOR COMMON SCENARIOS

### Scenario 1: VM on same network
```python
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=192.168.1.50;DATABASE=N4Universal;UID=sa;PWD=MyPass123;TrustServerCertificate=yes;'
```

### Scenario 2: VM with custom port
```python
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=192.168.1.50,1434;DATABASE=N4Universal;UID=sa;PWD=MyPass123;TrustServerCertificate=yes;'
```

### Scenario 3: VM with different database name
```python
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=192.168.1.50;DATABASE=ProductionDB;UID=sa;PWD=MyPass123;TrustServerCertificate=yes;'
```

---

**Need help? Just tell me your VM details and I'll give you the exact connection string!** 🚀

