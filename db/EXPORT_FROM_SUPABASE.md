# Export SQL from Supabase (generate & download)

You can get the current database schema (and optionally data) from your Supabase project in two ways.

---

## Option A: Supabase CLI (recommended)

### 1. Install the CLI

- **Windows (scoop):** `scoop bucket add supabase https://github.com/supabase/scoop-bucket.git` then `scoop install supabase`
- **npm:** `npm install -g supabase`
- **Other:** [Install Supabase CLI](https://supabase.com/docs/guides/cli/getting-started)

### 2. Link your project and dump schema

From the **project root** (where your `db` folder is):

```powershell
# One-time: link this repo to your Supabase project (you’ll be prompted for DB password)
supabase link --project-ref odylilpwvzupxxbmferz
```

Then generate and download the schema into the repo:

```powershell
# Schema only (no data) — saves to db/export/
.\scripts\export_supabase_schema.ps1
```

Or run the CLI directly:

```powershell
mkdir -Force db\export
supabase db dump --linked -f db/export/schema.sql
```

### 3. Dump without linking (using connection string)

If you prefer not to use `supabase link`, set your **database** connection string in `.env` (this is not the API URL/key):

1. In Supabase: **Project Settings → Database**.
2. Copy the **Connection string** (URI), e.g.  
   `postgresql://postgres.[PROJECT_REF]:[YOUR-PASSWORD]@aws-0-[REGION].pooler.supabase.com:5432/postgres`
3. In `.env` add (replace with your URI; if the password has special characters, percent-encode them):

   ```
   SUPABASE_DB_URL=postgresql://postgres.odylilpwvzupxxbmferz:YOUR_PASSWORD@aws-0-REGION.pooler.supabase.com:5432/postgres
   ```

4. Run:

   ```powershell
   .\scripts\export_supabase_schema.ps1 -UseDbUrl
   ```

---

## Option B: Manual export from Supabase Dashboard

1. Open [Supabase Dashboard](https://supabase.com/dashboard) → your project.
2. Go to **SQL Editor**.
3. Run a query that describes your schema (e.g. list tables):

   ```sql
   SELECT table_schema, table_name
   FROM information_schema.tables
   WHERE table_schema IN ('public', 'auth')
   ORDER BY table_schema, table_name;
   ```

The dashboard does not provide a one-click “download full schema as SQL”. For a full schema dump you need the CLI (Option A) or `pg_dump` with the same database URI (see Supabase docs: [Backup your database](https://supabase.com/docs/guides/platform/backups)).

---

## What gets exported

- **Schema only (default):** tables, types, indexes, constraints — no data. Safe to commit.
- **With data:** use CLI `--data-only` and `--use-copy` in a separate run; keep data dumps out of version control.

Output files are written under `db/export/`. Add `db/export/*.sql` to `.gitignore` if you only want to track the migration files in `db/*.sql` and not the exported dumps.
