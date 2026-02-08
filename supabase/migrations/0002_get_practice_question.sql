-- Spaced repetition: prefer questions wrong in last 14 days, then never attempted, then random.
CREATE OR REPLACE FUNCTION public.get_practice_question(p_topic_id uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_question_id uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  -- Prefer: wrong in last 14 days (random one)
  SELECT q.id INTO v_question_id
  FROM public.questions q
  INNER JOIN public.user_attempts ua ON ua.question_id = q.id AND ua.user_id = v_user_id AND ua.is_correct = false
  WHERE q.topic_id = p_topic_id AND q.is_active = true
    AND ua.attempted_at >= (now() - interval '14 days')
  ORDER BY random()
  LIMIT 1;

  IF v_question_id IS NOT NULL THEN
    RETURN v_question_id;
  END IF;

  -- Then: never attempted (random one)
  SELECT q.id INTO v_question_id
  FROM public.questions q
  LEFT JOIN public.user_attempts ua ON ua.question_id = q.id AND ua.user_id = v_user_id
  WHERE q.topic_id = p_topic_id AND q.is_active = true
    AND ua.id IS NULL
  ORDER BY random()
  LIMIT 1;

  IF v_question_id IS NOT NULL THEN
    RETURN v_question_id;
  END IF;

  -- Else: any active question (random)
  SELECT id INTO v_question_id
  FROM public.questions
  WHERE topic_id = p_topic_id AND is_active = true
  ORDER BY random()
  LIMIT 1;

  RETURN v_question_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_practice_question(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_practice_question(uuid) TO service_role;
