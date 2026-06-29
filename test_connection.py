import psycopg2

# Test connection without password
try:
    conn = psycopg2.connect(
        host='127.0.0.1',
        port=5432,
        database='analytics_db',
        user='analytics_user'
    )
    print("✓ Connection successful (no password)!")
    conn.close()
except Exception as e:
    print(f"✗ Connection failed (no password): {e}")

# Test with None password
try:
    conn = psycopg2.connect(
        host='127.0.0.1',
        port=5432,
        database='analytics_db',
        user='analytics_user',
        password=None
    )
    print("✓ Connection successful (None password)!")
    conn.close()
except Exception as e:
    print(f"✗ Connection failed (None password): {e}")

# Test with analytics_pass
try:
    conn = psycopg2.connect(
        host='127.0.0.1',
        port=5432,
        database='analytics_db',
        user='analytics_user',
        password='analytics_pass'
    )
    print("✓ Connection successful (with password)!")
    conn.close()
except Exception as e:
    print(f"✗ Connection failed (with password): {e}")


