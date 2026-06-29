import json
import logging
import sys
import os
import psycopg2
from confluent_kafka import Consumer, KafkaError, KafkaException
from datetime import datetime

logging.basicConfig(level=logging.INFO, format='%(asctime)s - %(levelname)s - %(message)s')

conf = {
    'bootstrap.servers': 'localhost:29092',
    'group.id': 'analytics_consumer_group',
    'auto.offset.reset': 'earliest'
}

topics = ['edi_error_events']  # Start with just one topic

# PostgreSQL configuration - LOCAL INSTALLATION (n4_analytics database)
PG_CONFIG = {
    'host': 'localhost',
    'port': 5432,
    'database': 'n4_analytics',
    'user': 'postgres',
    'password': 'root'
}

def get_pg_connection():
    """Create PostgreSQL connection"""
    try:
        conn = psycopg2.connect(**PG_CONFIG)
        return conn
    except Exception as e:
        logging.error(f"Failed to connect to PostgreSQL: {e}")
        return None

def create_table_if_not_exists():
    """Create edi_error_analytics table if it doesn't exist"""
    conn = get_pg_connection()
    if not conn:
        return False

    try:
        cursor = conn.cursor()

        # Create table for edi_error analytics
        create_table_query = """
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
            -- CDC metadata
            cdc_operation VARCHAR(20),
            cdc_lsn VARCHAR(50),
            kafka_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            inserted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        );

        CREATE INDEX IF NOT EXISTS idx_edi_error_gkey ON edi_error_analytics(gkey);
        CREATE INDEX IF NOT EXISTS idx_edi_error_severity ON edi_error_analytics(severity);
        CREATE INDEX IF NOT EXISTS idx_edi_error_created ON edi_error_analytics(created);
        """

        cursor.execute(create_table_query)
        conn.commit()
        cursor.close()
        conn.close()
        logging.info("PostgreSQL table edi_error_analytics created/verified successfully")
        return True

    except Exception as e:
        logging.error(f"Error creating table: {e}")
        return False

def insert_to_postgres(data):
    """Insert CDC data into PostgreSQL"""
    conn = get_pg_connection()
    if not conn:
        return False

    try:
        cursor = conn.cursor()

        # Extract operation type
        operation = data.get('operation', 'UNKNOWN')

        # Convert datetime strings to proper timestamps
        created = data.get('created')
        changed = data.get('changed')

        insert_query = """
        INSERT INTO edi_error_analytics (
            gkey, ediproc_gkey, editran_gkey, msg_key, msg_parms, msg_field,
            severity, created, creator, changed, changer, msg_parms_string,
            is_active, err_alert, cdc_operation, cdc_lsn
        ) VALUES (
            %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s
        )
        """

        values = (
            data.get('gkey'),
            data.get('ediproc_gkey'),
            data.get('editran_gkey'),
            data.get('msg_key'),
            data.get('msg_parms'),
            data.get('msg_field'),
            data.get('severity'),
            created,
            data.get('creator'),
            changed,
            data.get('changer'),
            data.get('msg_parms_string'),
            data.get('is_active'),
            data.get('err_alert'),
            operation,
            data.get('__$start_lsn')
        )

        cursor.execute(insert_query, values)
        conn.commit()
        cursor.close()
        conn.close()

        logging.info(f"✓ Inserted record gkey={data.get('gkey')} to PostgreSQL (operation={operation})")
        return True

    except Exception as e:
        logging.error(f"Error inserting to PostgreSQL: {e}")
        logging.error(f"Data: {json.dumps(data, default=str)}")
        return False

def process_message(msg):
    """Process Kafka message and insert to PostgreSQL"""
    topic = msg.topic()
    try:
        data = json.loads(msg.value().decode('utf-8'))
        operation = data.get('operation', 'UNKNOWN')

        logging.info(f"Received message from {topic}: gkey={data.get('gkey')}, operation={operation}")

        # Insert into PostgreSQL
        success = insert_to_postgres(data)

        if success:
            logging.info(f"✓ Successfully processed and stored in PostgreSQL")

        return success

    except json.JSONDecodeError as e:
        logging.error(f"Failed to decode JSON: {e}")
        return False
    except Exception as e:
        logging.error(f"Error processing message: {e}")
        return False

def main():
    # Create table on startup
    if not create_table_if_not_exists():
        logging.error("Failed to create/verify PostgreSQL table. Exiting...")
        sys.exit(1)

    consumer = Consumer(conf)

    try:
        consumer.subscribe(topics)
        logging.info(f"✓ Consumer started - Subscribed to: {topics}")
        logging.info(f"✓ Writing directly to PostgreSQL: {PG_CONFIG['host']}:{PG_CONFIG['port']}/{PG_CONFIG['database']}")
        logging.info("Waiting for messages...")

        while True:
            msg = consumer.poll(timeout=1.0)

            if msg is None:
                continue
            if msg.error():
                if msg.error().code() == KafkaError._PARTITION_EOF:
                    logging.info(f"{msg.topic()} [{msg.partition()}] reached end at offset {msg.offset()}")
                elif msg.error():
                    raise KafkaException(msg.error())
            else:
                process_message(msg)

    except KeyboardInterrupt:
        logging.info("Consumer stopped by user.")
    except Exception as e:
        logging.error(f"Consumer error: {e}")
    finally:
        consumer.close()
        logging.info("Consumer closed.")

if __name__ == '__main__':
    main()








