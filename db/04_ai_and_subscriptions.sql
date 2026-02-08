-- PilotX1 — AI interactions and subscriptions
-- Requires: 00_enums.sql, 01_core_tables.sql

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
