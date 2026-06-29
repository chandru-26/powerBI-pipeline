# 🔧 FIX POWER BI ERROR: Duplicate gkey Values

## ❌ THE PROBLEM

Power BI is incorrectly treating the `gkey` column as a **primary key** or unique identifier, but `gkey` can have **duplicate values** (it's a business key from the source system, not a database primary key).

**Error Message:**
```
Column 'gkey' in Table 'public edi_error_analytics' contains a duplicate value '248' 
and this is not allowed for columns on the one side of a many-to-one relationship 
or for columns that are used as the primary key of a table.
```

**Why This Happens:**
- The actual primary key is `id` (auto-incrementing SERIAL column)
- `gkey` is just a regular column that tracks the source system's key
- Multiple records can have the same `gkey` (e.g., updates, different error types for same transaction)
- Power BI auto-detected `gkey` as unique, which is WRONG

---

## ✅ THE SOLUTION

You need to tell Power BI to use `id` as the primary key, NOT `gkey`.

---

## 🔧 FIX METHOD 1: Power BI Desktop (RECOMMENDED)

### Step 1: Open Power BI Desktop
Open your Power BI file that's connected to PostgreSQL.

### Step 2: Go to Transform Data
1. Click **Transform Data** (or **Edit Queries**)
2. This opens the Power Query Editor

### Step 3: Select the Table
- In the left pane, click on **edi_error_analytics** (or **vw_edi_error_summary**)

### Step 4: Remove Auto-Detected Keys
1. Click **Home** tab
2. Click **Advanced Editor**
3. Look for any lines that mention `gkey` as a key
4. The query might look like this:

```m
let
    Source = PostgreSQL.Database("localhost", "analytics_db"),
    public_edi_error_analytics = Source{[Schema="public",Item="edi_error_analytics"]}[Data],
    #"Changed Type" = Table.TransformColumnTypes(public_edi_error_analytics,{{"id", Int64.Type}, {"gkey", Int64.Type}, ...})
in
    #"Changed Type"
```

### Step 5: Set Correct Primary Key
1. Close Advanced Editor
2. Right-click on **id** column
3. **DO NOT** select "Mark as Primary Key" (this is for data modeling, not this)
4. Instead, ensure `id` is the unique identifier

### Step 6: Close & Apply
1. Click **Close & Apply**
2. Power BI will reload the data

---

## 🔧 FIX METHOD 2: Power BI Data Model

### Step 1: Go to Model View
Click the **Model** icon on the left sidebar (third icon)

### Step 2: Check Table Properties
1. Click on the **edi_error_analytics** table
2. Look at the properties pane on the right

### Step 3: Remove Relationships Based on gkey
If you see any relationships using `gkey`:
1. Click on the relationship line
2. Press **Delete**
3. Recreate relationships using `id` instead

### Step 4: Mark Correct Key Column
1. Go back to **Data** view
2. Select the `id` column
3. In the ribbon, ensure it's recognized as the unique identifier

---

## 🔧 FIX METHOD 3: Recreate Connection (CLEAN START)

If the above methods don't work, start fresh:

### Step 1: Delete Existing Tables
1. In Power BI Desktop, go to **Model** view
2. Right-click on **edi_error_analytics**
3. Click **Delete**
4. Repeat for **vw_edi_error_summary** if present

### Step 2: Reconnect to PostgreSQL
1. Click **Get Data** → **PostgreSQL database**
2. Server: `localhost`
3. Database: `analytics_db`
4. Click **OK**

### Step 3: Use the VIEW (Recommended)
- Select **vw_edi_error_summary** ONLY
- Do NOT select both the table and view
- Click **Load**

### Step 4: Verify in Power Query Editor
1. Go to **Transform Data**
2. Click **Advanced Editor**
3. Ensure the query looks clean without key constraints

---

## 🎯 RECOMMENDED APPROACH

Use the **VIEW** instead of the raw table:

### Why Use vw_edi_error_summary?

✅ **Benefits:**
- Pre-calculated fields (severity_level, error_date_only, etc.)
- Cleaner column names (error_code instead of msg_key)
- No complex relationships needed
- Better performance

### Connection String:
```
Server: localhost
Database: analytics_db
Username: analytics_user
Password: analytics_pass
```

### Select:
- ✅ **vw_edi_error_summary** (the view)
- ❌ NOT edi_error_analytics (the raw table)

---

## 🧪 TEST YOUR FIX

After applying the fix:

### Step 1: Refresh Data
Click **Refresh** button in Power BI Desktop

### Step 2: Check for Errors
- Should NOT see any errors about duplicate gkey values
- Data should load successfully

### Step 3: Verify Record Count
Create a Card visual:
- Field: `id` (Count)
- Should show: **5** (or however many records you have)

### Step 4: Check Duplicate gkeys
Create a table:
```
Columns: gkey, id (Count)
```

You should see:
| gkey | Count of id |
|------|-------------|
| 55   | 2           |
| 248  | 2           |
| 350  | 1           |

This is NORMAL and CORRECT! `gkey` can have duplicates.

---

## 📊 CURRENT TEST DATA

I've inserted 5 test records into your PostgreSQL database:

| id | gkey | msg_key          | severity | 
|----|------|------------------|----------|
| 1  | 55   | CONNECTION_ERROR | ERROR    |
| 2  | 248  | VALIDATION_ERROR | WARNING  |
| 3  | 248  | DATA_ERROR       | ERROR    |
| 4  | 350  | PROCESS_SUCCESS  | INFO     |
| 5  | 55   | TIMEOUT_ERROR    | ERROR    |

**Note:** Both gkey=55 and gkey=248 have duplicate values - this is intentional and represents real-world scenarios where:
- Same transaction (gkey) has multiple errors
- Same process (gkey) is tracked over time with different events

---

## 🔍 VERIFY DATABASE

Run this to confirm data:

```powershell
docker exec postgres_analytics psql -U analytics_user -d analytics_db -c "SELECT id, gkey, msg_key, severity FROM edi_error_analytics ORDER BY id;"
```

---

## 💡 UNDERSTANDING THE DATA MODEL

```
edi_error_analytics table:
├── id (PRIMARY KEY) ← Use this for uniqueness
├── gkey (REGULAR COLUMN) ← Can have duplicates!
├── msg_key
├── severity
└── ... other columns
```

**Relationships in Power BI:**
- If you need to create relationships, use `id` column
- DO NOT create relationships based on `gkey`
- Each record is unique by `id`, not by `gkey`

---

## ✅ QUICK FIX CHECKLIST

- [ ] Open Power BI Desktop
- [ ] Go to Transform Data
- [ ] Delete edi_error_analytics table
- [ ] Get Data → PostgreSQL → Select vw_edi_error_summary
- [ ] Load data
- [ ] Click Refresh
- [ ] Verify no errors
- [ ] Create a simple table visual to test

---

## 🚀 NEXT STEPS

1. **Fix Power BI** using one of the methods above
2. **Refresh** your data
3. **Create visualizations**:
   - Card: Total Errors (count of id)
   - Pie Chart: Errors by Severity
   - Table: Recent errors (showing duplicates by gkey is OK!)
   - Bar Chart: Error types

4. **Test with live data**:
   - Run `insert-test-data-ssms.sql` in SQL Server
   - Wait 10 seconds for CDC pipeline
   - Refresh Power BI
   - New records should appear

---

**Need More Help?**
- Check: `COMPLETE_SETUP_GUIDE.md`
- Verify data: `verify-pipeline-simple.ps1`
- Connection guide: `powerbi-connection-guide.md`

---

**Remember:** Duplicate `gkey` values are NORMAL and EXPECTED! The error is Power BI's misunderstanding, not a data problem.

