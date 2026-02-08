import { createClient } from "@/lib/supabase/server";
import { getEntitlement } from "@/lib/entitlement";
import { NextResponse } from "next/server";

const FREE_DAILY_ATTEMPT_LIMIT = 30;

export async function POST(request: Request) {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) {
    return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  }

  const entitlement = await getEntitlement(supabase, user.id);
  if (entitlement === "free") {
    const startOfDayUTC = new Date();
    startOfDayUTC.setUTCHours(0, 0, 0, 0);
    const { count, error: countError } = await supabase
      .from("user_attempts")
      .select("id", { count: "exact", head: true })
      .eq("user_id", user.id)
      .gte("attempted_at", startOfDayUTC.toISOString());
    if (countError) {
      return NextResponse.json(
        { error: countError.message },
        { status: 500 }
      );
    if ((count ?? 0) >= FREE_DAILY_ATTEMPT_LIMIT) {
      return NextResponse.json(
        {
          ok: false,
          code: "LIMIT_REACHED",
          message:
            "הגעת למכסה היומית לתוכנית החינמית. שדרג ל-Pro לתרגול ללא הגבלה.",
        },
        { status: 402 }
      );
    }
  }

  let body: {
    question_id?: string;
    selected_option_id?: string | null;
    is_correct?: boolean;
    response_time_seconds?: number;
    source?: "practice" | "exam";
  };
  try {
    body = await request.json();
  } catch {
    return NextResponse.json({ error: "Invalid JSON" }, { status: 400 });
  }

  const { question_id, selected_option_id, is_correct, response_time_seconds, source } = body;
  if (!question_id || typeof is_correct !== "boolean") {
    return NextResponse.json(
      { error: "question_id and is_correct required" },
      { status: 400 }
    );
  }

  const { error } = await supabase.rpc("log_attempt", {
    p_question_id: question_id,
    p_selected_option_id: selected_option_id ?? null,
    p_is_correct: is_correct,
    p_response_time_seconds: response_time_seconds ?? null,
    p_source: source ?? "practice",
  });

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 500 });
  }

  return NextResponse.json({ ok: true });
}
