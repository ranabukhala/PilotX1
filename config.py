"""
PilotX1 — Supabase config from environment.
Set SUPABASE_URL and SUPABASE_ANON_KEY in .env (see .env.example).
"""
import os

SUPABASE_URL = os.environ.get("SUPABASE_URL", "").rstrip("/")
SUPABASE_ANON_KEY = os.environ.get("SUPABASE_ANON_KEY", "")


def get_supabase_client():
    """Create Supabase client. Requires: pip install supabase."""
    if not SUPABASE_URL or not SUPABASE_ANON_KEY:
        raise RuntimeError(
            "Set SUPABASE_URL and SUPABASE_ANON_KEY in .env (copy from .env.example)"
        )
    from supabase import create_client
    return create_client(SUPABASE_URL, SUPABASE_ANON_KEY)
