-- Optional: minimal auth.users for standalone PostgreSQL (no Supabase)
-- Only run this if you are NOT using Supabase. Supabase provides auth.users.
-- Creates a minimal users table and updates FK references to use it.

-- Create schema if using standalone auth
CREATE SCHEMA IF NOT EXISTS auth;

CREATE TABLE IF NOT EXISTS auth.users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- If you already ran the main migrations against auth.users, you're done.
-- If you need to build from scratch without Supabase, run the migrations
-- in order (00 -> 04); they reference auth.users which now exists here.
