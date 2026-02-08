-- PilotX1 — Sample data (run after migration): 2 topics, 2 questions each, Hebrew
-- Requires 0001_init.sql to be applied first.

-- Topic 1: מטאורולוגיה
INSERT INTO public.topics (slug, name, description, order_index)
VALUES ('meteorology', 'מטאורולוגיה', 'מזג אוויר ואטמוספירה', 1)
ON CONFLICT (slug) DO NOTHING;

-- Sub-topics for meteorology
INSERT INTO public.sub_topics (topic_id, slug, name, description, order_index)
SELECT id, 'wind', 'רוח', 'רוח ולחץ אוויר', 1 FROM public.topics WHERE slug = 'meteorology' LIMIT 1
ON CONFLICT (topic_id, slug) DO NOTHING;
INSERT INTO public.sub_topics (topic_id, slug, name, description, order_index)
SELECT id, 'clouds', 'עננים', 'סוגי עננים ומשמעות', 2 FROM public.topics WHERE slug = 'meteorology' LIMIT 1
ON CONFLICT (topic_id, slug) DO NOTHING;

-- Questions for meteorology (2)
INSERT INTO public.questions (topic_id, sub_topic_id, difficulty, type, question_text, explanation, source)
SELECT t.id, s.id, 2, 'multiple_choice',
  'מה מסמן ברומטר יורד בדרך כלל?',
  'לחץ יורד מקושר לרוב לתנאי מזג אוויר מתדרדרים.',
  'PilotX1 דוגמה'
FROM public.topics t
LEFT JOIN public.sub_topics s ON s.topic_id = t.id AND s.slug = 'wind'
WHERE t.slug = 'meteorology' LIMIT 1;
INSERT INTO public.question_options (question_id, option_text, is_correct, order_index)
SELECT q.id, o.option_text, o.is_correct, o.order_index
FROM (SELECT id FROM public.questions WHERE question_text = 'מה מסמן ברומטר יורד בדרך כלל?' LIMIT 1) q
CROSS JOIN (VALUES
  ('מזג אוויר משתפר', false, 1),
  ('מזג אוויר מתדרדר', true, 2)
) AS o(option_text, is_correct, order_index);

INSERT INTO public.questions (topic_id, sub_topic_id, difficulty, type, question_text, explanation, source)
SELECT t.id, s.id, 2, 'multiple_choice',
  'מהי רוח?',
  'רוח היא תנועת אוויר מאזור בלחץ גבוה לאזור בלחץ נמוך.',
  'PilotX1 דוגמה'
FROM public.topics t
LEFT JOIN public.sub_topics s ON s.topic_id = t.id AND s.slug = 'wind'
WHERE t.slug = 'meteorology' LIMIT 1;

INSERT INTO public.question_options (question_id, option_text, is_correct, order_index)
SELECT q.id, o.option_text, o.is_correct, o.order_index
FROM (SELECT id FROM public.questions WHERE question_text = 'מהי רוח?' LIMIT 1) q
CROSS JOIN (VALUES
  ('אוויר סטטי', false, 1),
  ('תנועת אוויר אופקית', true, 2)
) AS o(option_text, is_correct, order_index);

-- Topic 2: אווירודינמיקה
INSERT INTO public.topics (slug, name, description, order_index)
VALUES ('aerodynamics', 'אווירודינמיקה', 'כוחות ותנועה באוויר', 2)
ON CONFLICT (slug) DO NOTHING;

INSERT INTO public.sub_topics (topic_id, slug, name, description, order_index)
SELECT id, 'lift', 'עילוי', 'כוח עילוי', 1 FROM public.topics WHERE slug = 'aerodynamics' LIMIT 1
ON CONFLICT (topic_id, slug) DO NOTHING;

INSERT INTO public.questions (topic_id, sub_topic_id, difficulty, type, question_text, explanation, source)
SELECT t.id, s.id, 2, 'multiple_choice',
  'מהו כוח העילוי?',
  'עילוי נוצר עקב הפרש לחצים בין צד עליון לתחתון של הכנף.',
  'PilotX1 דוגמה'
FROM public.topics t
LEFT JOIN public.sub_topics s ON s.topic_id = t.id AND s.slug = 'lift'
WHERE t.slug = 'aerodynamics' LIMIT 1;

INSERT INTO public.question_options (question_id, option_text, is_correct, order_index)
SELECT q.id, o.option_text, o.is_correct, o.order_index
FROM (SELECT id FROM public.questions WHERE question_text = 'מהו כוח העילוי?' LIMIT 1) q
CROSS JOIN (VALUES
  ('כוח המרומם את המטוס', true, 1),
  ('כוח הכבידה', false, 2)
) AS o(option_text, is_correct, order_index);

INSERT INTO public.questions (topic_id, sub_topic_id, difficulty, type, question_text, explanation, source)
SELECT t.id, s.id, 2, 'multiple_choice',
  'מתי גוף במהירות קבועה נמצא בשיווי משקל?',
  'כשסכום כל הכוחות שווה לאפס.',
  'PilotX1 דוגמה'
FROM public.topics t
LEFT JOIN public.sub_topics s ON s.topic_id = t.id AND s.slug = 'lift'
WHERE t.slug = 'aerodynamics' LIMIT 1;

INSERT INTO public.question_options (question_id, option_text, is_correct, order_index)
SELECT q.id, o.option_text, o.is_correct, o.order_index
FROM (SELECT id FROM public.questions WHERE question_text = 'מתי גוף במהירות קבועה נמצא בשיווי משקל?' LIMIT 1) q
CROSS JOIN (VALUES
  ('כשהכוחות מאזנים זה את זה', true, 1),
  ('כשיש תאוצה', false, 2)
) AS o(option_text, is_correct, order_index);
