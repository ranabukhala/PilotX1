-- PilotX1 — Questions and options
-- Requires: 00_enums.sql, 01_core_tables.sql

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
