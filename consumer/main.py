import json
import logging
import sys
import os
import pandas as pd
from confluent_kafka import Consumer, KafkaError, KafkaException

logging.basicConfig(level=logging.INFO, format='%(asctime)s - %(levelname)s - %(message)s')

conf = {
    'bootstrap.servers': 'localhost:29092',
    'group.id': 'analytics_consumer_group',
    'auto.offset.reset': 'earliest'
}

topics = ['edi_error_events']  # Start with just one topic - add others as needed

# Create output directory for Pentaho staging
STAGING_DIR = '../pentaho/staging'
os.makedirs(STAGING_DIR, exist_ok=True)

def process_message(msg):
    topic = msg.topic()
    data = json.loads(msg.value().decode('utf-8'))
    logging.info(f"Received message from {topic}: {data.get('operation')} operation.")
    
    # Store to staging area for Pentaho
    file_name = f"{STAGING_DIR}/{topic}.csv"
    df = pd.DataFrame([data])
    
    if not os.path.isfile(file_name):
        df.to_csv(file_name, index=False, mode='w', header=True)
    else:
        df.to_csv(file_name, index=False, mode='a', header=False)

def main():
    consumer = Consumer(conf)
    
    try:
        consumer.subscribe(topics)
        logging.info(f"Subscribed to topics: {topics}")
        
        while True:
            msg = consumer.poll(timeout=1.0)
            
            if msg is None:
                continue
            if msg.error():
                if msg.error().code() == KafkaError._PARTITION_EOF:
                    # End of partition event
                    logging.info(f"{msg.topic()} [{msg.partition()}] reached end at offset {msg.offset()}")
                elif msg.error():
                    raise KafkaException(msg.error())
            else:
                process_message(msg)
                
    except KeyboardInterrupt:
        logging.info("Consumer stopped.")
    finally:
        consumer.close()

if __name__ == '__main__':
    main()
