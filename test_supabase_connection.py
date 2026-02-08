"""
PilotX1 — Test Supabase connection.
Loads .env, creates client, and runs a simple query.
"""
import os

try:
    from dotenv import load_dotenv
    load_dotenv()
except ImportError:
    pass  # rely on env already set

from config import get_supabase_client


def main():
    print("Testing Supabase connection...")
    try:
        client = get_supabase_client()
        # Simple query: list tables by selecting from a table that may exist.
        # If schema not applied yet, we still get a response (connection OK).
        r = client.table("profiles").select("id").limit(1).execute()
        print("OK — Connected to Supabase.")
        print(f"  Response: {r.data} (table 'profiles' exists)")
    except Exception as e:
        err = str(e).lower()
        if "schema cache" in err or "could not find the table" in err or "does not exist" in err:
            print("OK — Connected to Supabase (API reached).")
            print("  Table 'profiles' does not exist yet. Run db/schema.sql in Supabase SQL Editor.")
        else:
            print(f"Connection failed: {e}")
            raise


if __name__ == "__main__":
    main()
