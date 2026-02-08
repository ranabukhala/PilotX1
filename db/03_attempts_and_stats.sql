-- PilotX1 — User attempts and topic statistics
-- Requires: 00_enums.sql, 01_core_tables.sql, 02_questions.sql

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
