"""
PilotX1 — Apply db/schema.sql to your Supabase project (creates tables, types, indexes).

Requires: SUPABASE_DB_URL in .env (Project Settings → Database → Connection string).
Install: pip install psycopg2-binary python-dotenv
"""
from pathlib import Path
import sys

try:
    from dotenv import load_dotenv
    load_dotenv()
except ImportError:
    pass

import os

SUPABASE_DB_URL = os.environ.get("SUPABASE_DB_URL", "").strip()
SCHEMA_PATH = Path(__file__).resolve().parent.parent / "db" / "schema.sql"


def main():
    if not SUPABASE_DB_URL:
        print("SUPABASE_DB_URL is not set in .env")
        print()
        print("To create the schema in Supabase you can either:")
        print()
        print("  A) Run the SQL manually (no password in repo):")
        print("     1. Open https://supabase.com/dashboard → your project → SQL Editor")
        print("     2. Copy the contents of db/schema.sql and paste into a new query")
        print("     3. Click Run")
        print()
        print("  B) Use this script with a database connection string:")
        print("     1. In Supabase: Project Settings → Database")
        print("     2. Copy the Connection string (URI), e.g. Session mode")
        print("     3. In .env add: SUPABASE_DB_URL=postgresql://postgres.[ref]:[PASSWORD]@...")
        print("     4. Run this script again")
        sys.exit(1)

    if not SCHEMA_PATH.is_file():
        print(f"Schema file not found: {SCHEMA_PATH}")
        sys.exit(1)

    try:
        import psycopg2
    except ImportError:
        print("Install psycopg2: pip install psycopg2-binary")
        sys.exit(1)

    sql = SCHEMA_PATH.read_text(encoding="utf-8")

    print("Connecting to Supabase database...")
    try:
        conn = psycopg2.connect(SUPABASE_DB_URL)
        conn.autocommit = True
        cur = conn.cursor()
        cur.execute(sql)
        cur.close()
        conn.close()
    except Exception as e:
        if "already exists" in str(e).lower():
            print("Some objects already exist. Schema may already be applied.")
            print("Details:", e)
            sys.exit(0)
        print("Error applying schema:", e)
        sys.exit(1)

    print("Schema applied successfully. Tables and types created in Supabase.")


if __name__ == "__main__":
    main()
