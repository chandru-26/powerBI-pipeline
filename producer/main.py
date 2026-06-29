import pyodbc
from confluent_kafka import Producer
import json
import time
import sys
import logging
import os

logging.basicConfig(level=logging.INFO, format='%(asctime)s - %(levelname)s - %(message)s')

# Database configuration - Using Windows Authentication
conn_str = 'DRIVER={ODBC Driver 17 for SQL Server};SERVER=localhost;DATABASE=N4Universal;Trusted_Connection=yes;TrustServerCertificate=yes;'

# Kafka configuration
conf = {
    'bootstrap.servers': 'localhost:29092',
    'client.id': 'cdc-producer'
}
producer = Producer(conf)

def delivery_report(err, msg):
    if err is not None:
        logging.error(f"Message delivery failed: {err}")
    else:
        logging.info(f"Message delivered to {msg.topic()} [{msg.partition()}]")

def fetch_cdc_data(table_name, capture_instance, lsn_file):
    try:
        with open(lsn_file, 'r') as f:
            last_lsn = f.read().strip()
            if not last_lsn:
                last_lsn = None
    except FileNotFoundError:
        last_lsn = None

    try:
        conn = pyodbc.connect(conn_str)
        cursor = conn.cursor()
        
        if last_lsn:
            query = f"""
                DECLARE @begin_lsn binary(10) = sys.fn_cdc_increment_lsn(0x{last_lsn});
                DECLARE @end_lsn binary(10) = sys.fn_cdc_get_max_lsn();
                IF @begin_lsn < sys.fn_cdc_get_min_lsn('{capture_instance}')
                    SET @begin_lsn = sys.fn_cdc_get_min_lsn('{capture_instance}');
                
                IF @begin_lsn <= @end_lsn
                    SELECT __$operation, __$update_mask, __$start_lsn, * 
                    FROM cdc.fn_cdc_get_all_changes_{capture_instance}(@begin_lsn, @end_lsn, 'all')
            """
        else:
            query = f"""
                DECLARE @begin_lsn binary(10) = sys.fn_cdc_get_min_lsn('{capture_instance}');
                DECLARE @end_lsn binary(10) = sys.fn_cdc_get_max_lsn();
                IF @begin_lsn IS NOT NULL AND @end_lsn IS NOT NULL
                    SELECT __$operation, __$update_mask, __$start_lsn, * 
                    FROM cdc.fn_cdc_get_all_changes_{capture_instance}(@begin_lsn, @end_lsn, 'all')
            """
            
        cursor.execute(query)
        # Check if cursor has rows
        if cursor.description is None:
            return

        columns = [column[0] for column in cursor.description]
        rows = cursor.fetchall()
        
        latest_lsn = last_lsn
        
        for row in rows:
            data = dict(zip(columns, row))
            # Format operation
            op_code = data['__$operation']
            op_map = {1: 'DELETE', 2: 'INSERT', 3: 'UPDATE_BEFORE', 4: 'UPDATE_AFTER'}
            data['operation'] = op_map.get(op_code, 'UNKNOWN')
            
            # Serialize LSN to string (hex)
            current_lsn = data['__$start_lsn'].hex()
            latest_lsn = current_lsn
            
            # Convert datetime and bytes to string
            for key, val in data.items():
                if hasattr(val, 'isoformat'):
                    data[key] = val.isoformat()
                if isinstance(val, bytes):
                    data[key] = val.hex()
                    
            topic = f"{table_name.lower()}_events"
            producer.produce(topic, json.dumps(data), callback=delivery_report)
            producer.poll(0)
            
        producer.flush()
        
        if latest_lsn:
            with open(lsn_file, 'w') as f:
                f.write(latest_lsn)
                
    except pyodbc.Error as e:
        logging.error(f"Database error for {table_name}: {e}")
    except Exception as e:
        logging.error(f"Error fetching CDC for {table_name}: {e}")
    finally:
        if 'conn' in locals():
            conn.close()

if __name__ == '__main__':
    # Tables to track from N4Universal database
    tables = {
        'edi_error': 'dbo_edi_error',
        'edi_batch': 'dbo_edi_batch',
        'edi_interchange': 'dbo_edi_interchange',
        'edi_transaction': 'dbo_edi_transaction',
        'edi_session': 'dbo_edi_session',
        'edi_trading_partners': 'dbo_edi_trading_partners'
    }
    
    logging.info("Starting CDC Producer for N4Universal database...")
    logging.info(f"Tracking tables: {list(tables.keys())}")
    try:
        while True:
            for table, instance in tables.items():
                lsn_file = f"{table.lower()}_lsn.txt"
                fetch_cdc_data(table, instance, lsn_file)
            time.sleep(5)
    except KeyboardInterrupt:
        logging.info("Producer stopped.")
        sys.exit(0)
