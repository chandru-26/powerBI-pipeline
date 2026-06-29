import psycopg2
import sys

# Try to connect to local PostgreSQL
configs = [
    # Default postgres user
    {'host': 'localhost', 'port': 5432, 'database': 'postgres', 'user': 'postgres', 'password': 'postgres'},
    {'host': 'localhost', 'port': 5432, 'database': 'postgres', 'user': 'postgres', 'password': 'root'},
    {'host': 'localhost', 'port': 5432, 'database': 'postgres', 'user': 'postgres', 'password': ''},
    # Check n4_analytics directly
    {'host': 'localhost', 'port': 5432, 'database': 'n4_analytics', 'user': 'postgres', 'password': 'postgres'},
    {'host': 'localhost', 'port': 5432, 'database': 'n4_analytics', 'user': 'postgres', 'password': 'root'},
]

print("Testing local PostgreSQL connection...")
print("")

connected = False
working_config = None

for i, config in enumerate(configs, 1):
    try:
        conn = psycopg2.connect(**config)
        cursor = conn.cursor()
        cursor.execute("SELECT current_database(), current_user;")
        db, user = cursor.fetchone()
        cursor.close()
        conn.close()

        print(f"✓ Connection {i} SUCCESSFUL!")
        print(f"  Database: {db}")
        print(f"  User: {user}")
        print(f"  Config: host={config['host']}, database={config['database']}, user={config['user']}")

        connected = True
        working_config = config

        # If we connected to postgres, check for n4_analytics
        if db == 'postgres':
            conn = psycopg2.connect(**config)
            cursor = conn.cursor()
            cursor.execute("SELECT datname FROM pg_database WHERE datname='n4_analytics';")
            result = cursor.fetchone()
            if result:
                print(f"  ✓ Database 'n4_analytics' EXISTS!")
            else:
                print(f"  ℹ Database 'n4_analytics' does NOT exist - can create it")
            cursor.close()
            conn.close()

        break

    except psycopg2.OperationalError as e:
        print(f"✗ Connection {i} failed: {str(e)[:100]}")
    except Exception as e:
        print(f"✗ Connection {i} error: {str(e)[:100]}")

print("")

if connected:
    print("=" * 60)
    print("SUCCESS! Local PostgreSQL is accessible")
    print("=" * 60)
    print("")
    print("Working configuration:")
    for key, value in working_config.items():
        if key != 'password':
            print(f"  {key}: {value}")
        else:
            print(f"  {key}: {'*' * len(str(value))}")
else:
    print("=" * 60)
    print("COULD NOT CONNECT to local PostgreSQL")
    print("=" * 60)
    print("")
    print("Please provide:")
    print("1. PostgreSQL username (default: postgres)")
    print("2. PostgreSQL password")
    sys.exit(1)

