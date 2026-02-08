-- PilotX1 — Full schema (single file, run as-is)
-- For Supabase: auth.users exists. For standalone PG, run optional/standalone_users.sql first.

-- ----- ENUMs -----
CREATE TYPE user_role AS ENUM ('student', 'instructor', 'admin');
CREATE TYPE question_type AS ENUM ('multiple_choice', 'true_false', 'open');
CREATE TYPE attempt_source AS ENUM ('practice', 'exam');
CREATE TYPE subscription_status AS ENUM ('trialing', 'active', 'canceled', 'past_due');
CREATE TYPE ai_interaction_type AS ENUM ('explanation', 'quiz', 'study_plan');

-- ----- Core -----
CREATE TABLE public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users (id) ON DELETE CASCADE,
  full_name text,
  role user_role NOT NULL DEFAULT 'student',
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.topics (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug text UNIQUE NOT NULL,
  name text NOT NULL,
  description text,
  order_index integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.sub_topics (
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

-- ----- Questions -----
CREATE TABLE public.questions (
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

CREATE TABLE public.question_options (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  question_id uuid NOT NULL REFERENCES public.questions (id) ON DELETE CASCADE,
  option_text text NOT NULL,
  is_correct boolean NOT NULL DEFAULT false,
  order_index smallint NOT NULL DEFAULT 0
);

CREATE INDEX idx_questions_topic ON public.questions (topic_id);
CREATE INDEX idx_questions_sub_topic ON public.questions (sub_topic_id);
CREATE INDEX idx_question_options_question ON public.question_options (question_id);

-- ----- Attempts & stats -----
CREATE TABLE public.user_attempts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
  question_id uuid NOT NULL REFERENCES public.questions (id) ON DELETE CASCADE,
  selected_option_id uuid REFERENCES public.question_options (id) ON DELETE SET NULL,
  is_correct boolean NOT NULL,
  response_time_seconds integer,
  source attempt_source NOT NULL DEFAULT 'practice',
  attempted_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_user_attempts_user ON public.user_attempts (user_id);
CREATE INDEX idx_user_attempts_question ON public.user_attempts (question_id);
CREATE INDEX idx_user_attempts_user_topic ON public.user_attempts (user_id, question_id);

CREATE TABLE public.user_topic_stats (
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

CREATE INDEX idx_user_topic_stats_user ON public.user_topic_stats (user_id);

-- ----- AI & subscriptions -----
CREATE TABLE public.ai_interactions (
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

CREATE INDEX idx_ai_interactions_user ON public.ai_interactions (user_id);
CREATE INDEX idx_ai_interactions_user_topic ON public.ai_interactions (user_id, topic_id);

CREATE TABLE public.subscriptions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
  plan_code text NOT NULL,
  status subscription_status NOT NULL DEFAULT 'trialing',
  started_at timestamptz NOT NULL DEFAULT now(),
  current_period_end timestamptz,
  canceled_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_subscriptions_user ON public.subscriptions (user_id);
