import { createClient } from "@/lib/supabase/server";
import { NextResponse } from "next/server";
import OpenAI from "openai";

export const maxDuration = 60;

type CoachMode = "explain" | "quiz" | "plan";

const INTERACTION_TYPE_MAP: Record<
  CoachMode,
  "explanation" | "quiz" | "study_plan"
> = {
  explain: "explanation",
  quiz: "quiz",
  plan: "study_plan",
};

export type QuizQuestion = {
  question: string;
  options: [string, string, string, string];
  correctIndex: number;
  explanation: string;
};

function truncate(str: string, maxLen: number): string {
  if (str.length <= maxLen) return str;
  return str.slice(0, maxLen - 3) + "...";
}

function tryParseQuizJson(text: string): QuizQuestion[] | null {
  const trimmed = text.trim();
  const jsonMatch = trimmed.match(/\{[\s\S]*\}|\[[\s\S]*\]/);
  if (!jsonMatch) return null;
  try {
    const parsed = JSON.parse(jsonMatch[0]) as unknown;
    if (!Array.isArray(parsed)) return null;
    return parsed as QuizQuestion[];
  } catch {
    return null;
  }
}

export async function POST(request: Request) {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) {
    return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  }

  const apiKey = process.env.OPENAI_API_KEY;
  const model = process.env.OPENAI_MODEL ?? "gpt-4o-mini";
  if (!apiKey) {
    return NextResponse.json(
      { error: "OPENAI_API_KEY not configured" },
      { status: 503 }
    );
  }

  let body: {
    topicSlug?: string;
    subTopicSlug?: string;
    mode?: CoachMode;
    difficulty?: number;
  };
  try {
    body = await request.json();
  } catch {
    return NextResponse.json({ error: "Invalid JSON" }, { status: 400 });
  }

  const { topicSlug, subTopicSlug, mode = "explain", difficulty } = body;
  if (!topicSlug || !["explain", "quiz", "plan"].includes(mode)) {
    return NextResponse.json(
      { error: "topicSlug and mode (explain|quiz|plan) required" },
      { status: 400 }
    );
  }

  const { data: topic } = await supabase
    .from("topics")
    .select("id, name, slug")
    .eq("slug", topicSlug)
    .eq("is_active", true)
    .single();

  if (!topic) {
    return NextResponse.json({ error: "Topic not found" }, { status: 404 });
  }

  let subTopicId: string | null = null;
  if (subTopicSlug) {
    const { data: sub } = await supabase
      .from("sub_topics")
      .select("id")
      .eq("topic_id", topic.id)
      .eq("slug", subTopicSlug)
      .single();
    subTopicId = sub?.id ?? null;
  }

  const { data: stats } = await supabase
    .from("user_topic_stats")
    .select("total_attempts, correct_attempts, avg_time_seconds")
    .eq("user_id", user.id)
    .eq("topic_id", topic.id)
    .maybeSingle();

  const { data: questionRows } = await supabase
    .from("questions")
    .select("id")
    .eq("topic_id", topic.id)
    .eq("is_active", true);
  const questionIds = (questionRows ?? []).map((q) => q.id);

  let recentAttempts: { question_text: string; is_correct: boolean }[] = [];
  if (questionIds.length > 0) {
    const { data: attempts } = await supabase
      .from("user_attempts")
      .select("question_id, is_correct, questions(question_text)")
      .eq("user_id", user.id)
      .in("question_id", questionIds)
      .order("attempted_at", { ascending: false })
      .limit(10);
    recentAttempts = (attempts ?? []).map((a: { questions: { question_text: string } | null; is_correct: boolean }) => ({
      question_text:
        (a.questions as { question_text: string } | null)?.question_text ?? "",
      is_correct: a.is_correct,
    }));
  }

  const accuracy =
    stats && stats.total_attempts > 0
      ? Math.round((stats.correct_attempts / stats.total_attempts) * 100)
      : null;
  const avgTime = stats?.avg_time_seconds ?? null;
  const weakAreas =
    recentAttempts.filter((a) => !a.is_correct).map((a) => a.question_text) ||
    [];

  const sysPrompt = `אתה מדריך תיאוריה לטיסה אולטרה-קלית. ענה בעברית בקצרה וברור. התאם את ההסבר לחולשות התלמיד לפי הסטטיסטיקות והטעויות האחרונות.`;

  const diffNum = typeof difficulty === "number" ? difficulty : 3;
  const statsContext =
    accuracy != null
      ? `סטטיסטיקות תלמיד: דיוק ${accuracy}%, ממוצע זמן ${avgTime ?? "?"} שניות.`
      : "אין עדיין סטטיסטיקות.";
  const mistakesContext =
    weakAreas.length > 0
      ? `שאלות שנכשל בהן לאחרונה: ${weakAreas.slice(0, 5).join(" | ")}.`
      : "";

  let userPrompt: string;
  let responseFormat = "טקסט חופשי";

  if (mode === "quiz") {
    responseFormat = `החזר רק JSON תקין בלבד, בלי טקסט לפני או אחרי. מערך של 5 שאלות אמריקאיות. כל אובייקט: "question": "טקסט השאלה", "options": ["א","ב","ג","ד"], "correctIndex": 0-3, "explanation": "הסבר קצר". דוגמה: [{"question":"...","options":["א","ב","ג","ד"],"correctIndex":0,"explanation":"..."}]`;
    userPrompt = `נושא: ${topic.name}. ${statsContext} ${mistakesContext}
רמת קושי מבוקשת: ${diffNum} (1-5).
צור 5 שאלות אמריקאיות (4 אפשרויות כל אחת) בעברית. ${responseFormat}`;
  } else if (mode === "explain") {
    userPrompt = `נושא: ${topic.name}. ${statsContext} ${mistakesContext}
תן שיעור קצר על הנושא, 3 נקודות מפתח, ו-2 שאלות מיני לבדיקה.`;
  } else {
    userPrompt = `נושא: ${topic.name}. ${statsContext} ${mistakesContext}
בנה תוכנית לימוד ל-7 ימים (משימות יומיות) שמתמקדת בחולשות.`;
  }

  const openai = new OpenAI({ apiKey });
  const messages: OpenAI.Chat.ChatCompletionMessageParam[] = [
    { role: "system", content: sysPrompt },
    { role: "user", content: userPrompt },
  ];

  let completion: OpenAI.Chat.ChatCompletion;
  try {
    completion = await openai.chat.completions.create({
      model,
      messages,
      temperature: 0.6,
    });
  } catch (err) {
    const msg = err instanceof Error ? err.message : "OpenAI error";
    return NextResponse.json({ error: msg }, { status: 502 });
  }

  const rawContent = completion.choices[0]?.message?.content?.trim() ?? "";
  let data: unknown;
  let summary: string;

  if (mode === "quiz") {
    let parsed = tryParseQuizJson(rawContent);
    if (!parsed && rawContent) {
      const retryCompletion = await openai.chat.completions.create({
        model,
        messages: [
          { role: "system", content: sysPrompt },
          { role: "user", content: userPrompt },
          { role: "assistant", content: rawContent },
          {
            role: "system",
            content:
              "תקן את התשובה להחזיר רק JSON תקין: מערך של 5 אובייקטים עם question, options (מערך 4 מחרוזות), correctIndex (0-3), explanation. ללא markdown או טקסט חופשי.",
          },
        ],
        temperature: 0.2,
      });
      const retryContent =
        retryCompletion.choices[0]?.message?.content?.trim() ?? "";
      parsed = tryParseQuizJson(retryContent);
    }
    if (!parsed || !Array.isArray(parsed) || parsed.length === 0) {
      return NextResponse.json(
        { error: "Failed to parse quiz JSON from model" },
        { status: 502 }
      );
    }
    data = parsed;
    summary = `חידון ${parsed.length} שאלות`;
  } else {
    data = rawContent;
    summary = truncate(rawContent, 120);
  }

  const interactionType = INTERACTION_TYPE_MAP[mode];
  const { error: insertErr } = await supabase.from("ai_interactions").insert({
    user_id: user.id,
    topic_id: topic.id,
    sub_topic_id: subTopicId,
    interaction_type: interactionType,
    prompt: truncate(userPrompt, 2000),
    response: rawContent,
    summary,
  });

  if (insertErr) {
    return NextResponse.json(
      { error: "Failed to save interaction: " + insertErr.message },
      { status: 500 }
    );
  }

  return NextResponse.json({ ok: true, data });
}
