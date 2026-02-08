# PilotX1 — תיאוריה טיסה אולטרה־קל

MVP ללימוד תיאוריה לטיסה אולטרה־קלית: Next.js, Supabase, ומאמן AI (OpenAI).

## Setup

1. **Clone and install**
   ```bash
   npm install
   ```

2. **Environment**
   - Copy `.env.example` to `.env.local` (for Next.js).
   - Fill in Supabase and optional OpenAI keys (see [Required env vars](#required-env-vars)).

3. **Database**
   - Apply migrations (see [Migrations](#migrations)).
   - Optionally run seed (see [Seed](#seed)).

4. **Run**
   ```bash
   npm run dev
   ```
   Open [http://localhost:3000](http://localhost:3000).

## Migrations

Supabase migrations live in `supabase/migrations/`:

- `0001_init.sql` — Core schema: enums, tables (profiles, topics, sub_topics, questions, question_options, user_attempts, user_topic_stats, ai_interactions, subscriptions), RLS, trigger, `log_attempt` RPC.
- `0002_get_practice_question.sql` — `get_practice_question(p_topic_id)` for spaced-repetition question selection.

**How to run:**

- **Supabase Dashboard:** SQL Editor → paste each migration file → Run (in order).
- **Supabase CLI:** From project root, `supabase db push` (or `supabase migration up` if using local DB).

For a full schema description and optional standalone PostgreSQL steps, see `db/README.md`.

## Seed

- **Supabase:** Use the SQL Editor to run `supabase/seed.sql` (or the contents of your seed file).
- **Script:** `scripts/seed_test_data.py` can populate test data if configured (see script and env).

## Required env vars

| Variable | Where | Description |
|----------|--------|-------------|
| `NEXT_PUBLIC_SUPABASE_URL` | `.env.local` | Supabase project URL |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | `.env.local` | Supabase anon (public) key |
| `OPENAI_API_KEY` | `.env.local` | OpenAI API key (for AI Coach) |
| `OPENAI_MODEL` | `.env.local` (optional) | Model name, default: `gpt-4o-mini` |

For schema export or DB scripts you may also use:

- `SUPABASE_URL` / `SUPABASE_ANON_KEY` (e.g. in `.env` for scripts).
- `SUPABASE_DB_URL` (connection string) only for scripts that need direct DB access; never expose in the browser.

## RLS and service role

- **RLS:** All user-facing tables use Row Level Security. Users only see their own rows (`user_id = auth.uid()`). The app uses the **anon** key with the user’s session; no service role key in the Next.js app.
- **Service role:** Used only for admin scripts or backend jobs that must bypass RLS (e.g. exporting data). Never use the service role key in client-side or in `NEXT_PUBLIC_*` env vars.
- **RPCs:** `log_attempt` and `get_practice_question` are `SECURITY DEFINER` and use `auth.uid()` inside the DB; they are called with the authenticated user’s session.

## AI Coach endpoint

**Route:** `POST /api/ai/coach`  
**Auth:** Required (session cookie).  
**Body (JSON):**

- `topicSlug` (string, required)
- `subTopicSlug` (string, optional)
- `mode` (string, required): `explain` | `quiz` | `plan`
- `difficulty` (number, optional): 1–5, used when `mode === 'quiz'`

**Response:** `{ ok: true, data: ... }` — for `quiz`, `data` is an array of `{ question, options, correctIndex, explanation }`; for `explain` and `plan`, `data` is a string.

### cURL examples

Replace `BASE` with your app origin (e.g. `http://localhost:3000`) and ensure you have a logged-in session (cookie or use a token in a header if you add such support).

**Explain (short lesson + takeaways + mini questions):**
```bash
curl -X POST "%BASE%/api/ai/coach" \
  -H "Content-Type: application/json" \
  -d "{\"topicSlug\":\"meteorology\",\"mode\":\"explain\"}" \
  --cookie "sb-...=..." 
```

**Quiz (5 multiple-choice questions, difficulty 3):**
```bash
curl -X POST "%BASE%/api/ai/coach" \
  -H "Content-Type: application/json" \
  -d "{\"topicSlug\":\"meteorology\",\"mode\":\"quiz\",\"difficulty\":3}" \
  --cookie "sb-...=..."
```

**7-day study plan:**
```bash
curl -X POST "%BASE%/api/ai/coach" \
  -H "Content-Type: application/json" \
  -d "{\"topicSlug\":\"meteorology\",\"mode\":\"plan\"}" \
  --cookie "sb-...=..."
```

With sub-topic (if your app supports it):
```bash
curl -X POST "%BASE%/api/ai/coach" \
  -H "Content-Type: application/json" \
  -d "{\"topicSlug\":\"meteorology\",\"subTopicSlug\":\"wind\",\"mode\":\"explain\"}" \
  --cookie "sb-...=..."
```

## Freemium gating

- **Pro:** User has a row in `public.subscriptions` with `status` in `('trialing','active')` and `current_period_end` is null or `> now()`.
- **Free:** Otherwise. Free users are limited to **30 attempts per day** (practice + exam combined, UTC day). When exceeded, the attempt API returns **402** with body:  
  `{ ok: false, code: 'LIMIT_REACHED', message: '...' }`.

No payment implementation is included; only the gating logic and daily limit are implemented.

## Spaced repetition (practice)

Practice question selection prefers, in order:

1. Questions the user got **wrong** in the **last 14 days**
2. Questions **never attempted**
3. **Random** from the topic

Implemented in the DB via `get_practice_question(p_topic_id)` and used by the practice page.
