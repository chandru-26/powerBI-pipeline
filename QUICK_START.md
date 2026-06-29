# 🚀 QUICK START GUIDE - 3 SIMPLE STEPS

## ⚡ FASTEST WAY TO RUN YOUR PROJECT

### STEP 1: Start Docker Services (1 minute)

Open PowerShell and run:

```powershell
cd "C:\powerbi work"
docker-compose up -d
```

Wait for:
```
✔ Container zookeeper       Started
✔ Container kafka          Started  
✔ Container kafka-ui       Started
```

---

### STEP 2: Start Producer & Consumer (2 terminals)

**Terminal 1 - Producer:**
```powershell
cd "C:\powerbi work\producer"
python main.py
```

Wait for:
```
✓ Connected to SQL Server
✓ Producer started
Polling for changes every 5 seconds...
```
**KEEP THIS RUNNING!**

---

**Terminal 2 - Consumer:**
```powershell
cd "C:\powerbi work\consumer"
python main_postgres.py
```

Wait for:
```
✓ PostgreSQL table created/verified
✓ Consumer started
Waiting for messages...
```
**KEEP THIS RUNNING!**

---

### STEP 3: Test the Pipeline (1 minute)

Run the test script:

```powershell
cd "C:\powerbi work"
.\test-full-pipeline.ps1
```

This will:
1. ✅ Check everything is running
2. ✅ Insert test data into SQL Server
3. ✅ Wait 15 seconds for pipeline to process
4. ✅ Verify data reached PostgreSQL
5. ✅ Show you the results!

---

## ✅ SUCCESS! What Next?

If the test passed, you'll see:
```
✅ ✅ ✅  PIPELINE IS WORKING!  ✅ ✅ ✅
```

**Now connect Power BI:**

1. Open **Power BI Desktop**
2. **Get Data** → **PostgreSQL Database**
3. Enter:
   - Server: `localhost`
   - Database: `n4_analytics`
   - Username: `postgres`
   - Password: `root`
4. Select: `vw_edi_error_summary`
5. Click **Load**

---

## 🧪 Manual Testing

Want to test manually? Insert data in SSMS:

```sql
USE N4Universal;
GO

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
    12345,
    'MY_TEST_ERROR',
    'ERROR',
    GETDATE(),
    'ME',
    'Testing my pipeline!',
    1
);
GO
```

Then:
1. Wait 10-20 seconds
2. Refresh Power BI
3. See your new record!

---

## 📊 Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                     YOUR COMPUTER (LOCAL)                    │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  📊 SQL Server                  📊 PostgreSQL 18             │
│  ├─ N4Universal (DB)            ├─ n4_analytics (DB)        │
│  └─ edi_error (Table)           └─ edi_error_analytics      │
│      ↓ You insert here               ↑ Data lands here     │
│      ↓                                ↑                      │
│  🐍 Producer.py                  🐍 Consumer.py              │
│     (Reads CDC)                     (Writes data)           │
│      ↓                                ↑                      │
│      └────────────→  KAFKA  ─────────┘                      │
│                    (Streaming)                              │
│                                                              │
│  ┌────────────────────────────────────────────┐             │
│  │  DOCKER CONTAINERS                         │             │
│  │  - Kafka (message broker)                  │             │
│  │  - Zookeeper (coordinator)                 │             │
│  │  - Kafka-UI (http://localhost:8080)        │             │
│  └────────────────────────────────────────────┘             │
│                                                              │
│  💻 Power BI Desktop                                        │
│     ↑ Queries PostgreSQL                                    │
│     └─ Shows your dashboard                                 │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

---

## 🔍 What's Running Where?

| Component | Where | What It Does |
|-----------|-------|--------------|
| **SQL Server** | Local Windows | Source database - you insert data here |
| **PostgreSQL** | Local Windows | Destination database - analytics data |
| **Producer** | Python script (local) | Reads from SQL Server, publishes to Kafka |
| **Consumer** | Python script (local) | Reads from Kafka, writes to PostgreSQL |
| **Kafka** | Docker | Streams messages between Producer and Consumer |
| **Zookeeper** | Docker | Manages Kafka |
| **Kafka-UI** | Docker | Web interface to see messages |
| **Power BI** | Local Windows | Displays the data |

---

## ⏱️ How Long Does It Take?

From SQL Server insert to PostgreSQL:

1. SQL Server CDC detection: **2-5 seconds**
2. Producer polling: **0-5 seconds** (polls every 5 sec)
3. Kafka streaming: **< 1 second**
4. Consumer processing: **< 1 second**
5. PostgreSQL insert: **< 1 second**

**Total: 10-20 seconds** 🚀

Then click **Refresh** in Power BI to see it!

---

## 🆘 Quick Troubleshooting

### Producer not starting?
```powershell
# Check SQL Server is running
sqlcmd -S localhost -U sa -P "YourStrong@Passw0rd" -Q "SELECT @@VERSION"
```

### Consumer not starting?
```powershell
# Check PostgreSQL service
Get-Service postgresql-x64-18
Start-Service postgresql-x64-18
```

### Kafka not running?
```powershell
# Check Docker
docker ps

# Restart if needed
docker-compose restart
```

### Data not flowing?
```powershell
# Run full test
.\test-full-pipeline.ps1

# Check Kafka UI
# Open browser: http://localhost:8080
```

---

## 📁 Important Files

| File | What It Does |
|------|--------------|
| `HOW_TO_RUN_PROJECT.md` | Complete detailed guide |
| `test-full-pipeline.ps1` | Automated test script |
| `test-local-n4-analytics.ps1` | Check PostgreSQL setup |
| `LOCAL_POSTGRES_POWERBI_GUIDE.md` | Power BI connection guide |

---

## 🎯 Remember

**3 Things Must Be Running:**
1. ✅ Docker containers (Kafka, Zookeeper, Kafka-UI)
2. ✅ Producer Python script
3. ✅ Consumer Python script

**To Test:**
- Insert in SQL Server → Wait 15 sec → Check PostgreSQL → Refresh Power BI

**To See Data:**
- Power BI needs manual **Refresh** click to show latest data

---

**You're Ready! Start with Step 1 above!** 🚀

