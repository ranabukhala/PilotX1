-- PilotX1 / Ultralight theory platform — init migration
-- Idempotent where reasonable: extensions, trigger, functions, policies

-- Extensions
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ENUM types
DO $$ BEGIN
  CREATE TYPE user_role AS ENUM ('student', 'instructor', 'admin');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
DO $$ BEGIN
  CREATE TYPE question_type AS ENUM ('multiple_choice', 'true_false', 'open');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
DO $$ BEGIN
  CREATE TYPE attempt_source AS ENUM ('practice', 'exam');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
DO $$ BEGIN
  CREATE TYPE subscription_status AS ENUM ('trialing', 'active', 'canceled', 'past_due');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
DO $$ BEGIN
  CREATE TYPE ai_interaction_type AS ENUM ('explanation', 'quiz', 'study_plan');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- Tables (public schema)
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users (id) ON DELETE CASCADE,
  full_name text,
  role user_role NOT NULL DEFAULT 'student',
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.topics (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug text UNIQUE NOT NULL,
  name text NOT NULL,
  description text,
  order_index integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.sub_topics (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  topic_id uuid NOT NULL REFERENCES public.topics (id) ON DELETE CASCADE,
  slug text NOT NULL,
  name text NOT NULL,
  description text,
  order_index integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (topic_id, slug)
);

CREATE TABLE IF NOT EXISTS public.questions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  topic_id uuid NOT NULL REFERENCES public.topics (id) ON DELETE RESTRICT,
  sub_topic_id uuid REFERENCES public.sub_topics (id) ON DELETE SET NULL,
  difficulty smallint NOT NULL DEFAULT 2,
  type question_type NOT NULL DEFAULT 'multiple_choice',
  question_text text NOT NULL,
  explanation text,
  source text,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.question_options (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  question_id uuid NOT NULL REFERENCES public.questions (id) ON DELETE CASCADE,
  option_text text NOT NULL,
  is_correct boolean NOT NULL DEFAULT false,
  order_index smallint NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS public.user_attempts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
  question_id uuid NOT NULL REFERENCES public.questions (id) ON DELETE CASCADE,
  selected_option_id uuid REFERENCES public.question_options (id) ON DELETE SET NULL,
  is_correct boolean NOT NULL,
  response_time_seconds integer,
  source attempt_source NOT NULL DEFAULT 'practice',
  attempted_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.user_topic_stats (
  id bigserial PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
  topic_id uuid NOT NULL REFERENCES public.topics (id) ON DELETE CASCADE,
  total_attempts integer NOT NULL DEFAULT 0,
  correct_attempts integer NOT NULL DEFAULT 0,
  avg_time_seconds numeric(10,2),
  last_practiced_at timestamptz,
  is_weak boolean NOT NULL DEFAULT false,
  UNIQUE (user_id, topic_id)
);

CREATE TABLE IF NOT EXISTS public.ai_interactions (
  id bigserial PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
  topic_id uuid REFERENCES public.topics (id) ON DELETE SET NULL,
  sub_topic_id uuid REFERENCES public.sub_topics (id) ON DELETE SET NULL,
  interaction_type ai_interaction_type NOT NULL,
  prompt text,
  response text,
  summary text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.subscriptions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
  plan_code text NOT NULL,
  status subscription_status NOT NULL DEFAULT 'trialing',
  started_at timestamptz NOT NULL DEFAULT now(),
  current_period_end timestamptz,
  canceled_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_questions_topic ON public.questions (topic_id);
CREATE INDEX IF NOT EXISTS idx_questions_sub_topic ON public.questions (sub_topic_id);
CREATE INDEX IF NOT EXISTS idx_question_options_question ON public.question_options (question_id);
CREATE INDEX IF NOT EXISTS idx_user_attempts_user ON public.user_attempts (user_id);
CREATE INDEX IF NOT EXISTS idx_user_attempts_question ON public.user_attempts (question_id);
CREATE INDEX IF NOT EXISTS idx_ai_interactions_user ON public.ai_interactions (user_id);
CREATE INDEX IF NOT EXISTS idx_ai_interactions_user_topic ON public.ai_interactions (user_id, topic_id);
CREATE INDEX IF NOT EXISTS idx_subscriptions_user ON public.subscriptions (user_id);
CREATE INDEX IF NOT EXISTS idx_user_topic_stats_user ON public.user_topic_stats (user_id);

-- RLS
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_topic_stats ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_interactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscriptions ENABLE ROW LEVEL SECURITY;

-- Drop existing policies for idempotency (by name)
DROP POLICY IF EXISTS "profiles_select_own" ON public.profiles;
DROP POLICY IF EXISTS "profiles_insert_own" ON public.profiles;
DROP POLICY IF EXISTS "profiles_update_own" ON public.profiles;
DROP POLICY IF EXISTS "user_attempts_select_own" ON public.user_attempts;
DROP POLICY IF EXISTS "user_attempts_insert_own" ON public.user_attempts;
DROP POLICY IF EXISTS "user_topic_stats_select_own" ON public.user_topic_stats;
DROP POLICY IF EXISTS "user_topic_stats_insert_own" ON public.user_topic_stats;
DROP POLICY IF EXISTS "user_topic_stats_update_own" ON public.user_topic_stats;
DROP POLICY IF EXISTS "ai_interactions_select_own" ON public.ai_interactions;
DROP POLICY IF EXISTS "ai_interactions_insert_own" ON public.ai_interactions;
DROP POLICY IF EXISTS "subscriptions_select_own" ON public.subscriptions;
DROP POLICY IF EXISTS "subscriptions_insert_own" ON public.subscriptions;
DROP POLICY IF EXISTS "subscriptions_update_own" ON public.subscriptions;

CREATE POLICY "profiles_select_own" ON public.profiles FOR SELECT USING (id = auth.uid());
CREATE POLICY "profiles_insert_own" ON public.profiles FOR INSERT WITH CHECK (id = auth.uid());
CREATE POLICY "profiles_update_own" ON public.profiles FOR UPDATE USING (id = auth.uid());

CREATE POLICY "user_attempts_select_own" ON public.user_attempts FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "user_attempts_insert_own" ON public.user_attempts FOR INSERT WITH CHECK (user_id = auth.uid());

CREATE POLICY "user_topic_stats_select_own" ON public.user_topic_stats FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "user_topic_stats_insert_own" ON public.user_topic_stats FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY "user_topic_stats_update_own" ON public.user_topic_stats FOR UPDATE USING (user_id = auth.uid());

CREATE POLICY "ai_interactions_select_own" ON public.ai_interactions FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "ai_interactions_insert_own" ON public.ai_interactions FOR INSERT WITH CHECK (user_id = auth.uid());

CREATE POLICY "subscriptions_select_own" ON public.subscriptions FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "subscriptions_insert_own" ON public.subscriptions FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY "subscriptions_update_own" ON public.subscriptions FOR UPDATE USING (user_id = auth.uid());

-- Trigger: auto-create profile on new auth user
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, role)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.email),
    'student'
  );
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- RPC: log attempt and upsert user_topic_stats
CREATE OR REPLACE FUNCTION public.log_attempt(
  p_question_id uuid,
  p_selected_option_id uuid,
  p_is_correct boolean,
  p_response_time_seconds integer,
  p_source attempt_source DEFAULT 'practice'
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_topic_id uuid;
  v_prev_total integer;
  v_prev_correct integer;
  v_prev_avg numeric;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT topic_id INTO v_topic_id FROM public.questions WHERE id = p_question_id;
  IF v_topic_id IS NULL THEN
    RAISE EXCEPTION 'Question not found';
  END IF;

  INSERT INTO public.user_attempts (user_id, question_id, selected_option_id, is_correct, response_time_seconds, source)
  VALUES (v_user_id, p_question_id, p_selected_option_id, p_is_correct, p_response_time_seconds, p_source);

  INSERT INTO public.user_topic_stats (user_id, topic_id, total_attempts, correct_attempts, avg_time_seconds, last_practiced_at)
  VALUES (v_user_id, v_topic_id, 1, CASE WHEN p_is_correct THEN 1 ELSE 0 END, p_response_time_seconds::numeric, now())
  ON CONFLICT (user_id, topic_id) DO UPDATE SET
    total_attempts = user_topic_stats.total_attempts + 1,
    correct_attempts = user_topic_stats.correct_attempts + CASE WHEN p_is_correct THEN 1 ELSE 0 END,
    avg_time_seconds = (
      (user_topic_stats.avg_time_seconds * user_topic_stats.total_attempts + COALESCE(p_response_time_seconds, 0))
      / (user_topic_stats.total_attempts + 1)
    ),
    last_practiced_at = now();
END;
$$;

GRANT EXECUTE ON FUNCTION public.log_attempt(uuid, uuid, boolean, integer, attempt_source) TO authenticated;
GRANT EXECUTE ON FUNCTION public.log_attempt(uuid, uuid, boolean, integer, attempt_source) TO service_role;
