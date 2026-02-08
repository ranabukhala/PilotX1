# PilotX1 — Database (Stage 1)

Database infrastructure for the PilotX1 pilot theory learning platform.

## Schema overview

| File | Contents |
|------|----------|
| `00_enums.sql` | `user_role`, `question_type`, `attempt_source`, `subscription_status`, `ai_interaction_type` |
| `01_core_tables.sql` | `profiles`, `topics`, `sub_topics` |
| `02_questions.sql` | `questions`, `question_options` + indexes |
| `03_attempts_and_stats.sql` | `user_attempts`, `user_topic_stats` + indexes |
| `04_ai_and_subscriptions.sql` | `ai_interactions`, `subscriptions` + indexes |

## Running the migrations

**Order:** Run in numeric order: `00` → `01` → `02` → `03` → `04`.

### With Supabase

**Option 1 — SQL Editor (no DB password in repo)**  
1. Open [Supabase Dashboard](https://supabase.com/dashboard) → your project → **SQL Editor**.  
2. Open `db/schema.sql`, copy all, paste into a new query, then **Run**.  
3. All tables and types are created in one go.

**Option 2 — Script (from project)**  
1. In Supabase: **Project Settings → Database** → copy the **Connection string** (URI).  
2. In `.env` add: `SUPABASE_DB_URL=postgresql://postgres.[ref]:[PASSWORD]@...`  
3. Run: `pip install psycopg2-binary python-dotenv` then `python scripts/apply_schema_to_supabase.py`

### With standalone PostgreSQL

1. Create a database and connect to it.
2. If you don’t have an `auth.users` table, run `optional/standalone_users.sql` first (creates `auth` schema and minimal `auth.users`).
3. Run the five migration files in order:

```bash
psql -d your_database -f db/00_enums.sql
psql -d your_database -f db/01_core_tables.sql
psql -d your_database -f db/02_questions.sql
psql -d your_database -f db/03_attempts_and_stats.sql
psql -d your_database -f db/04_ai_and_subscriptions.sql
```

## Main entities

- **profiles** — User profile and role (`student` / `instructor` / `admin`), linked to `auth.users`.
- **topics** / **sub_topics** — Theory topics (e.g. Meteorology → Wind).
- **questions** / **question_options** — Questions with difficulty, type (multiple_choice, true_false, open), and explanation.
- **user_attempts** — Per-question answers with correctness, time, and source (practice/exam).
- **user_topic_stats** — Aggregated stats per user per topic (attempts, correct, avg time, weak flag).
- **ai_interactions** — AI usage (explanation, quiz, study_plan) with optional prompt/response/summary.
- **subscriptions** — Plans and status (trialing, active, canceled, past_due).

## Later: MongoDB

This schema is designed for PostgreSQL (e.g. Supabase). When you add MongoDB, you can:

- Keep PostgreSQL for auth, subscriptions, and reporting, and use MongoDB for content (topics, questions) and/or analytics, or
- Map this relational model into documents (e.g. topic documents with embedded sub_topics and questions) and sync or migrate as needed.

The migration files stay as the single source of truth for the relational design.
