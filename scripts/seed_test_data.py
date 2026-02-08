"""
PilotX1 — Insert one test row into each table (Supabase).

Uses SUPABASE_DB_URL. Requires at least one user in auth.users (create one in
Authentication → Users, or sign up once in the app).
Run: pip install psycopg2-binary python-dotenv && python scripts/seed_test_data.py
"""
from pathlib import Path
import os
import uuid

try:
    from dotenv import load_dotenv  # pyright: ignore[reportMissingImports]
    load_dotenv()
except ImportError:
    pass

SUPABASE_DB_URL = os.environ.get("SUPABASE_DB_URL", "").strip()


def main():
    if not SUPABASE_DB_URL:
        print("Set SUPABASE_DB_URL in .env (Project Settings → Database → Connection string).")
        return 1

    try:
        import psycopg2  # pyright: ignore[reportMissingModuleSource]
        from psycopg2.extras import RealDictCursor  # pyright: ignore[reportMissingModuleSource]
    except ImportError:
        print("Install: pip install psycopg2-binary")
        return 1

    conn = psycopg2.connect(SUPABASE_DB_URL)
    conn.autocommit = False
    cur = conn.cursor(cursor_factory=RealDictCursor)

    try:
        # 1) Get one existing user (must exist for profiles, attempts, etc.)
        cur.execute("SELECT id FROM auth.users LIMIT 1")
        row = cur.fetchone()
        if not row:
            print("No user in auth.users. Create one in Supabase: Authentication → Users (or sign up once), then run again.")
            return 1
        user_id = row["id"]
        print(f"Using user id: {user_id}")

        # 2) profiles
        cur.execute(
            "INSERT INTO public.profiles (id, full_name, role) VALUES (%s, %s, %s) ON CONFLICT (id) DO UPDATE SET full_name = EXCLUDED.full_name",
            (str(user_id), "Test Pilot", "student"),
        )
        print("  profiles: 1 row")

        # 3) topics
        cur.execute(
            """INSERT INTO public.topics (slug, name, description, order_index)
               VALUES ('meteorology', 'מטאורולוגיה', 'Weather and atmosphere', 1)
               RETURNING id""",
        )
        topic_id = cur.fetchone()["id"]
        print("  topics: 1 row")

        # 4) sub_topics
        cur.execute(
            """INSERT INTO public.sub_topics (topic_id, slug, name, description, order_index)
               VALUES (%s, 'wind', 'רוח', 'Wind and pressure', 1)
               RETURNING id""",
            (topic_id,),
        )
        sub_topic_id = cur.fetchone()["id"]
        print("  sub_topics: 1 row")

        # 5) questions
        cur.execute(
            """INSERT INTO public.questions (topic_id, sub_topic_id, difficulty, type, question_text, explanation, source)
               VALUES (%s, %s, 2, 'multiple_choice', 'What does a falling barometer usually indicate?', 'Falling pressure often means worsening weather.', 'PilotX1 test')
               RETURNING id""",
            (topic_id, sub_topic_id),
        )
        question_id = cur.fetchone()["id"]
        print("  questions: 1 row")

        # 6) question_options (2 options, one correct)
        cur.execute(
            """INSERT INTO public.question_options (question_id, option_text, is_correct, order_index)
               VALUES (%s, 'Improving weather', false, 1)
               RETURNING id""",
            (question_id,),
        )
        option_wrong_id = cur.fetchone()["id"]
        cur.execute(
            """INSERT INTO public.question_options (question_id, option_text, is_correct, order_index)
               VALUES (%s, 'Worsening weather', true, 2)
               RETURNING id""",
            (question_id,),
        )
        option_correct_id = cur.fetchone()["id"]
        print("  question_options: 2 rows")

        # 7) user_attempts
        cur.execute(
            """INSERT INTO public.user_attempts (user_id, question_id, selected_option_id, is_correct, response_time_seconds, source)
               VALUES (%s, %s, %s, true, 12, 'practice')""",
            (user_id, question_id, option_correct_id),
        )
        print("  user_attempts: 1 row")

        # 8) user_topic_stats
        cur.execute(
            """INSERT INTO public.user_topic_stats (user_id, topic_id, total_attempts, correct_attempts, avg_time_seconds, last_practiced_at, is_weak)
               VALUES (%s, %s, 1, 1, 12.0, now(), false)
               ON CONFLICT (user_id, topic_id) DO UPDATE SET
                 total_attempts = user_topic_stats.total_attempts + 1,
                 correct_attempts = user_topic_stats.correct_attempts + 1,
                 last_practiced_at = now()""",
            (user_id, topic_id),
        )
        print("  user_topic_stats: 1 row")

        # 9) ai_interactions
        cur.execute(
            """INSERT INTO public.ai_interactions (user_id, topic_id, sub_topic_id, interaction_type, prompt, response, summary)
               VALUES (%s, %s, %s, 'explanation', 'Explain wind shear', 'Wind shear is...', 'Brief summary for memory')""",
            (user_id, topic_id, sub_topic_id),
        )
        print("  ai_interactions: 1 row")

        # 10) subscriptions
        cur.execute(
            """INSERT INTO public.subscriptions (user_id, plan_code, status, current_period_end)
               VALUES (%s, 'free', 'active', now() + interval '30 days')""",
            (user_id,),
        )
        print("  subscriptions: 1 row")

        conn.commit()
        print("\nDone. One document in each collection for testing.")
        return 0

    except Exception as e:
        conn.rollback()
        print("Error:", e)
        return 1
    finally:
        cur.close()
        conn.close()


if __name__ == "__main__":
    exit(main())
