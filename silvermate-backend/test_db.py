import psycopg2
from config import settings

print(f"Testing connection to: {settings.DATABASE_URL}")

try:
    # Parse the DATABASE_URL
    # Format: postgresql://user:password@host:port/database
    url = settings.DATABASE_URL.replace("postgresql://", "")
    user_pass, host_db = url.split("@")
    user, password = user_pass.split(":")
    host_port, database = host_db.split("/")
    host, port = host_port.split(":")
    
    print(f"Host: {host}")
    print(f"Port: {port}")
    print(f"Database: {database}")
    print(f"User: {user}")
    
    # Try to connect
    conn = psycopg2.connect(
        host=host,
        port=port,
        database=database,
        user=user,
        password=password
    )
    
    print("✅ Connection successful!")
    
    # Test query
    cur = conn.cursor()
    cur.execute("SELECT version();")
    version = cur.fetchone()
    print(f"PostgreSQL version: {version[0]}")
    
    cur.close()
    conn.close()
    
except psycopg2.OperationalError as e:
    print(f"❌ Connection failed: {e}")
    print("\nPossible issues:")
    print("1. PostgreSQL is not running on port 5433")
    print("2. Database 'silvermate' does not exist")
    print("3. User 'postgres' password is incorrect")
    print("4. PostgreSQL is not accepting connections")
except Exception as e:
    print(f"❌ Error: {e}")
