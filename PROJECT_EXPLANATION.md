# Beginner's Guide to the Real-Time Analytics Project

This document provides a clear, step-by-step explanation of this real-time data analytics project. It is designed for beginners who want to understand the entire workflow from start to finish.

## 1. What is this Project?

In simple terms, this project automatically captures data changes from a **SQL Server** database and displays them in a **Power BI** dashboard in near real-time (typically within 10-20 seconds).

Imagine an online store. When a new sale is recorded in the main database (SQL Server), this pipeline ensures that the CEO can see that sale on their Power BI dashboard almost instantly, without anyone needing to manually refresh or run reports.

## 2. The Core Technologies

This project uses several key technologies working together. Think of it like a factory assembly line:

| Technology | Role in the Project | Analogy |
| :--- | :--- | :--- |
| **SQL Server** | **Source Database** | Where the raw materials (data) are created. |
| **Change Data Capture (CDC)** | **Change Detector** | A quality inspector who spots every new or changed item. |
| **Python Producer** | **Data Shipper** | A worker who picks up the changed items and puts them on a conveyor belt. |
| **Apache Kafka** | **Conveyor Belt** | A fast and reliable conveyor belt that transports items. |
| **Python Consumer** | **Data Receiver** | A worker who picks up items from the conveyor belt and prepares them for storage. |
| **PostgreSQL** | **Analytics Warehouse** | A well-organized warehouse where the final products are stored. |
| **Power BI** | **Dashboard** | The showroom where the final products are displayed. |

## 3. Project Architecture

Here is a simple diagram showing how the components are connected:

```
[SQL Server] -> [Python Producer] -> [Kafka] -> [Python Consumer] -> [PostgreSQL] -> [Power BI]
```

1.  **SQL Server**: The starting point. It holds the original data (e.g., `edi_error` table).
2.  **Python Producer**: A script that constantly watches the SQL Server for changes using a feature called Change Data Capture (CDC). When it sees a change, it sends a message to Kafka.
3.  **Kafka**: A high-speed messaging system that takes the message from the Producer and holds it until the Consumer is ready for it. This prevents data loss if one part of the system is temporarily down.
4.  **Python Consumer**: Another script that is always listening to Kafka. When a new message arrives, it reads it and inserts the data into the PostgreSQL database.
5.  **PostgreSQL**: An analytics database that stores the data in a format optimized for reporting.
6.  **Power BI**: The final visualization tool that connects to PostgreSQL to create charts and dashboards that display the data.

## 4. Step-by-Step Data Workflow

Let's follow a single piece of data as it moves through the pipeline:

**Step 1: A New Record is Inserted into SQL Server**
A new error record is added to the `edi_error` table in the `N4Universal` database.

**Step 2: CDC Captures the Change**
SQL Server's built-in CDC feature automatically logs this new record in a special "change table".

**Step 3: The Producer Script Detects the Change**
The Python producer script (`producer/main.py`) is polling the CDC tables every few seconds. It sees the new record, packages it into a standardized format (JSON), and sends it to Kafka.

**Step 4: The Message is Published to a Kafka Topic**
The message is sent to a specific channel in Kafka called a "topic" (in this case, `edi_error_events`). Kafka holds this message securely.

**Step 5: The Consumer Script Receives the Message**
The Python consumer script (`consumer/main_postgres.py`) is subscribed to the `edi_error_events` topic. It instantly receives the new message from Kafka.

**Step 6: The Data is Written to PostgreSQL**
The consumer processes the message and runs an `INSERT` command to add the new record to the `edi_error_analytics` table in the `n4_analytics` PostgreSQL database.

**Step 7: Power BI Displays the New Data**
When you refresh your Power BI dashboard (or when its automatic refresh cycle runs), it queries the PostgreSQL database and the new record appears in your visuals, such as a card showing the total error count.

**The entire process, from Step 1 to Step 6, typically takes only 10-20 seconds!**

## 5. How to Run the Project

To see the pipeline in action, you need to start the different components in the correct order.

**Prerequisites:**
*   Docker Desktop is installed and running.
*   Python is installed.
*   You have access to the SQL Server and PostgreSQL databases.

**Step 1: Start the Infrastructure (Kafka)**
Open a terminal, navigate to the `C:\powerbi work` directory, and run:
```powershell
docker-compose up -d
```
This command starts Kafka and its related services in the background.

**Step 2: Start the Python Producer**
Open a **new** terminal, navigate to the producer directory, and run:
```powershell
cd "C:\powerbi work\producer"
pip install -r requirements.txt
python main.py
```
This script will start polling SQL Server for changes. Keep this terminal window open.

**Step 3: Start the Python Consumer**
Open a **third** terminal, navigate to the consumer directory, and run:
```powershell
cd "C:\powerbi work\consumer"
pip install -r requirements.txt
python main_postgres.py
```
This script will start listening for messages from Kafka. Keep this terminal window open.

**The pipeline is now live!**

## 6. How to Test the Pipeline

Now that everything is running, you can test the flow by generating a new piece of data.

**Step 1: Insert a Test Record into SQL Server**
You can use a tool like SQL Server Management Studio (SSMS) or run the provided test script. In a **new** terminal, run:
```powershell
& "C:\powerbi work\test-pipeline.ps1"
```
This script inserts new test records into the `edi_error` table.

**Step 2: Watch the Terminals**
-   **Producer Terminal**: You will see log messages indicating that it found new changes and sent them to Kafka.
-   **Consumer Terminal**: You will see log messages indicating that it received the messages and inserted them into PostgreSQL.

**Step 3: Verify in Power BI**
1.  Open your Power BI report.
2.  Connect it to the `n4_analytics` PostgreSQL database.
3.  Click the **Refresh** button.
4.  You will see your visuals update with the new data you just inserted! For example, a card showing the total count of errors will increase.

Congratulations! You have now successfully run and tested a complete real-time data pipeline.

