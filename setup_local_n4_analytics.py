import psycopg2
from datetime import datetime, timedelta

# Connect to local PostgreSQL
config = {
    'host': 'localhost',
    'port': 5432,
    'database': 'n4_analytics',
    'user': 'postgres',
    'password': 'root'
}

try:
    conn = psycopg2.connect(**config)
    cursor = conn.cursor()

    print("=" * 70)
    print("SETTING UP n4_analytics DATABASE FOR POWER BI")
    print("=" * 70)
    print("")

    # Check if table exists
    cursor.execute("""
        SELECT EXISTS (
            SELECT FROM information_schema.tables
            WHERE table_schema = 'public'
            AND table_name = 'edi_error_analytics'
        );
    """)
    table_exists = cursor.fetchone()[0]

    if table_exists:
        print("✓ Table 'edi_error_analytics' already exists")
        cursor.execute("SELECT COUNT(*) FROM edi_error_analytics;")
        count = cursor.fetchone()[0]
        print(f"  Current record count: {count}")
    else:
        print("Creating table 'edi_error_analytics'...")

        # Create table
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS edi_error_analytics (
                id SERIAL PRIMARY KEY,
                gkey BIGINT,
                ediproc_gkey BIGINT,
                editran_gkey BIGINT,
                msg_key VARCHAR(255),
                msg_parms TEXT,
                msg_field VARCHAR(255),
                severity VARCHAR(50),
                created TIMESTAMP,
                creator VARCHAR(30),
                changed TIMESTAMP,
                changer VARCHAR(30),
                msg_parms_string TEXT,
                is_active BOOLEAN,
                err_alert VARCHAR(255),
                cdc_operation VARCHAR(20),
                cdc_lsn VARCHAR(50),
                kafka_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                inserted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            );
        """)

        # Create indexes
        cursor.execute("CREATE INDEX IF NOT EXISTS idx_edi_error_gkey ON edi_error_analytics(gkey);")
        cursor.execute("CREATE INDEX IF NOT EXISTS idx_edi_error_severity ON edi_error_analytics(severity);")
        cursor.execute("CREATE INDEX IF NOT EXISTS idx_edi_error_created ON edi_error_analytics(created);")
        cursor.execute("CREATE INDEX IF NOT EXISTS idx_edi_error_msg_key ON edi_error_analytics(msg_key);")

        conn.commit()
        print("✓ Table created successfully")

    print("")

    # Check if view exists
    cursor.execute("""
        SELECT EXISTS (
            SELECT FROM information_schema.views
            WHERE table_schema = 'public'
            AND table_name = 'vw_edi_error_summary'
        );
    """)
    view_exists = cursor.fetchone()[0]

    if view_exists:
        print("✓ View 'vw_edi_error_summary' already exists")
    else:
        print("Creating view 'vw_edi_error_summary'...")

        cursor.execute("""
            CREATE OR REPLACE VIEW vw_edi_error_summary AS
            SELECT
                id,
                gkey,
                msg_key as error_code,
                severity,
                created as error_date,
                creator,
                msg_parms_string as error_message,
                is_active,
                cdc_operation as operation_type,
                inserted_at as analytics_timestamp,
                CASE
                    WHEN severity = 'ERROR' THEN 3
                    WHEN severity = 'WARNING' THEN 2
                    WHEN severity = 'INFO' THEN 1
                    ELSE 0
                END as severity_level,
                DATE(created) as error_date_only,
                EXTRACT(HOUR FROM created) as error_hour,
                DATE(inserted_at) as analytics_date
            FROM edi_error_analytics;
        """)

        conn.commit()
        print("✓ View created successfully")

    print("")

    # Insert test data if table is empty
    cursor.execute("SELECT COUNT(*) FROM edi_error_analytics;")
    count = cursor.fetchone()[0]

    if count == 0:
        print("Inserting test data...")

        now = datetime.now()

        cursor.execute("""
            INSERT INTO edi_error_analytics (
                gkey, ediproc_gkey, msg_key, severity, created, creator,
                msg_parms_string, is_active, cdc_operation
            ) VALUES
            (%s, %s, %s, %s, %s, %s, %s, %s, %s),
            (%s, %s, %s, %s, %s, %s, %s, %s, %s),
            (%s, %s, %s, %s, %s, %s, %s, %s, %s),
            (%s, %s, %s, %s, %s, %s, %s, %s, %s),
            (%s, %s, %s, %s, %s, %s, %s, %s, %s);
        """, (
            55, 10001, 'CONNECTION_ERROR', 'ERROR', now - timedelta(hours=2), 'SYSTEM',
            'Database connection timeout', True, 'INSERT',

            248, 10002, 'VALIDATION_ERROR', 'WARNING', now - timedelta(hours=1), 'VALIDATOR',
            'Invalid data format', True, 'INSERT',

            248, 10003, 'DATA_ERROR', 'ERROR', now - timedelta(minutes=30), 'PROCESSOR',
            'Duplicate record detected', True, 'INSERT',

            350, 10004, 'PROCESS_SUCCESS', 'INFO', now - timedelta(minutes=15), 'SYSTEM',
            'Batch processed successfully', True, 'INSERT',

            55, 10005, 'TIMEOUT_ERROR', 'ERROR', now - timedelta(minutes=5), 'SYSTEM',
            'Connection timeout retry failed', True, 'INSERT'
        ))

        conn.commit()
        print("✓ Test data inserted (5 records)")
    else:
        print(f"ℹ Table already has {count} records - skipping test data insert")

    print("")
    print("=" * 70)
    print("DATABASE SETUP COMPLETE!")
    print("=" * 70)
    print("")

    # Show sample data
    cursor.execute("""
        SELECT id, gkey, msg_key, severity,
               TO_CHAR(created, 'YYYY-MM-DD HH24:MI') as created
        FROM edi_error_analytics
        ORDER BY id
        LIMIT 10;
    """)

    rows = cursor.fetchall()

    if rows:
        print("Sample data in table:")
        print("")
        print(f"{'ID':<5} {'gkey':<6} {'Error Code':<20} {'Severity':<10} {'Created'}")
        print("-" * 70)
        for row in rows:
            print(f"{row[0]:<5} {row[1]:<6} {row[2]:<20} {row[3]:<10} {row[4]}")

    print("")
    print("=" * 70)
    print("POWER BI CONNECTION DETAILS")
    print("=" * 70)
    print("")
    print("Server:     localhost")
    print("Database:   n4_analytics")
    print("Username:   postgres")
    print("Password:   root")
    print("")
    print("SELECT:     vw_edi_error_summary")
    print("")

    cursor.close()
    conn.close()

    print("✓ Setup completed successfully!")

except Exception as e:
    print(f"✗ Error: {e}")
    import traceback
    traceback.print_exc()

