# Real-Time Analytics Platform Implementation

This repository contains the complete implementation of a real-time analytics platform using SQL Server, CDC, Kafka, Pentaho Data Integration, PostgreSQL, and Power BI.

## 1. Architecture Diagram

```mermaid
flowchart TD
    subgraph Source Layer
        SQLServer[(SQL Server\nSource Database)] 
        CDC[SQL Server CDC]
        SQLServer --> CDC
    end

    subgraph Messaging Layer
        Producer[Python CDC Producer]
        KafkaCluster[Kafka Cluster]
        Consumer[Python Analytics Consumer]
        CDC -->|Fetch Changes| Producer
        Producer -->|Publish Events| KafkaCluster
        KafkaCluster -->|Consume Events| Consumer
    end

    subgraph Transformation Layer
        StagingFolder[Local Staging / CSV]
        Pentaho[Pentaho Data Integration (ETL)]
        Consumer -->|Write Staging Data| StagingFolder
        StagingFolder -->|Read Data| Pentaho
    end

    subgraph Analytics & Visualization Layer
        Postgres[(PostgreSQL\nAnalytics DB)]
        PBIGateway[Power BI On-Premises Gateway]
        PBI[Power BI Dashboard]
        Pentaho -->|Load Facts/Dims| Postgres
        Postgres -->|Direct Query / Import| PBIGateway
        PBIGateway -->|Data Refresh| PBI
    end
```

## 2. Folder Structure

```text
C:\powerbi work\
├── docker-compose.yml         # Defines SQL Server, Postgres, Kafka, Zookeeper, Kafka UI
├── sql_server/
│   └── init.sql               # Database, Table, and CDC initialization for Source
├── postgres/
│   └── init.sql               # Star schema (Facts and Dimensions) for Analytics
├── producer/
│   ├── requirements.txt       # Python dependencies (confluent-kafka, pyodbc)
│   └── main.py                # Polls CDC tables, pushes to Kafka
├── consumer/
│   ├── requirements.txt       # Python dependencies (confluent-kafka, pandas)
│   └── main.py                # Reads Kafka topics, stages data as CSV for Pentaho
└── pentaho/
    └── staging/               # Output directory where consumer drops CSV files
```

## 3. Data Flow Explanation

1. **How CDC Captures Changes:** 
   When `sys.sp_cdc_enable_table` is executed, SQL Server begins reading the transaction log asynchronously. Any `INSERT`, `UPDATE`, or `DELETE` on the monitored tables (Customers, Orders, Products, Shipments) is written to internal CDC tracking tables along with an Operation Code and a Log Sequence Number (LSN).

2. **How Producer Pushes Data to Kafka:** 
   The Python Producer (`producer/main.py`) continuously polls the SQL Server CDC function `fn_cdc_get_all_changes_<instance>`. It keeps track of the last processed LSN in a local text file. When new changes are found, it packages the payload into a JSON object, serializes it, and publishes it to the corresponding Kafka topic (e.g., `customers_events`).

3. **How Consumer Reads Kafka Messages:** 
   The Python Consumer (`consumer/main.py`) subscribes to the Kafka topics. When an event arrives, it deserializes the JSON payload and appends the record into a staging CSV file inside the `pentaho/staging` directory.

4. **How Pentaho Loads PostgreSQL:** 
   Pentaho Data Integration (PDI) runs scheduled Jobs (`.kjb`) and Transformations (`.ktr`). The transformations read the staged CSV files, perform data cleansing (e.g., deduplication based on LSN, handling `UPDATE` vs `INSERT`), calculate necessary KPIs, look up surrogate keys, and then use "Table Output" or "Insert/Update" steps to load the `Fact` and `Dim` tables in PostgreSQL.

5. **How Power BI Refreshes Data Through Gateway:** 
   Power BI Desktop is used to build the dashboards using the PostgreSQL connector. Once published to the Power BI Service, the On-Premises Data Gateway acts as a bridge. The Power BI Service securely requests a dataset refresh via the Gateway, which queries the local PostgreSQL database and pushes the updated dataset back to the cloud.

## 4. CDC Setup Step-by-Step

1. Ensure SQL Server Agent is running (Required for the CDC capture job to execute).
2. Run the script in `sql_server/init.sql`. This script performs the following:
   - Enables CDC at the Database level using `sys.sp_cdc_enable_db`.
   - Creates the transactional schema and tables.
   - Enables CDC on specific tables using `sys.sp_cdc_enable_table`.
3. Verify CDC is running by querying `SELECT * FROM cdc.change_tables`.

## 5. Pentaho Data Integration Setup Guide

**Jobs (`.kjb`)**
- Create a Master Job called `jb_master_etl.kjb`.
- Use the **Start** step, followed by **Transformation** steps for Dimensions, then **Transformation** steps for Facts.
- Set the job to trigger on a schedule (e.g., every 5 minutes).

**Transformations (`.ktr`)**
- **Dimension Loading (e.g., `tr_load_dim_customer.ktr`):**
  - Use a **CSV file input** step to read `customers_events.csv`.
  - Use a **Filter rows** step to handle `INSERT` (add new row) vs `UPDATE` (update existing row) vs `DELETE` (mark as inactive).
  - Use a **Dimension lookup/update** step mapped to PostgreSQL `DimCustomer`.
- **Fact Loading (e.g., `tr_load_fact_orders.ktr`):**
  - Read `orders_events.csv`.
  - Use **Database lookup** steps to fetch `CustomerKey` from `DimCustomer` based on `CustomerID`.
  - Use **Table output** to insert records into `FactOrders`.

## 6. Power BI Gateway Setup Guide

**Gateway Architecture:**
The On-Premises Data Gateway runs as a Windows service on a machine with network access to the PostgreSQL database. It creates a secure outbound connection (Azure Service Bus) to the Power BI Service, removing the need to open inbound firewall ports.

**Steps:**
1. Download and install the **On-Premises Data Gateway** (Standard mode) from Microsoft.
2. Sign in with your Power BI Service account.
3. Register the Gateway and give it a name (e.g., `Local-Analytics-Gateway`).
4. In Power BI Service, go to **Settings > Manage Gateways**.
5. Add a new Data Source under your Gateway cluster. 
   - **Type:** PostgreSQL.
   - **Server:** `localhost` (or the IP of the machine running Docker).
   - **Database:** `analytics_db`.
   - **Credentials:** Basic (`analytics_user` / `analytics_pass`).
6. Go to your dataset settings and map it to this new Gateway Data Source.
7. Configure the **Scheduled Refresh** frequency (e.g., Daily or 8 times a day for Pro licenses).

## 7. Monitoring Guide

1. **Kafka Monitoring:**
   - Access **Kafka UI** at `http://localhost:8080`.
   - Monitor Topic sizes, partition health, and message throughput.
   
2. **Consumer Lag Monitoring:**
   - In Kafka UI, navigate to the `Consumers` tab.
   - Check the `analytics_consumer_group` to ensure the `Lag` column is near zero. High lag indicates the Python consumer is failing or processing too slowly.

3. **Pentaho Job Monitoring:**
   - Configure Pentaho Logging in the Job settings to write logs to a dedicated PostgreSQL table or log file.
   - Monitor the execution time of transformations to detect bottlenecks.

4. **PostgreSQL Monitoring:**
   - Connect using pgAdmin or DBeaver.
   - Query `pg_stat_activity` to monitor active connections and long-running queries.
   - Monitor table bloat and index usage on the Fact tables.

## 8. How to Run Locally

1. Start Infrastructure:
   ```bash
   docker-compose up -d
   ```
2. Initialize SQL Server and PostgreSQL databases (You can execute the provided `.sql` files using DBeaver, pgAdmin, or SSMS).
3. Start the Producer:
   ```bash
   cd producer
   pip install -r requirements.txt
   python main.py
   ```
4. Start the Consumer (in a new terminal):
   ```bash
   cd consumer
   pip install -r requirements.txt
   python main.py
   ```
5. Configure your Pentaho transformations to point to the `pentaho/staging` directory and the PostgreSQL database.
6. Connect Power BI Desktop to PostgreSQL (`localhost:5432`) and build your dashboard.
