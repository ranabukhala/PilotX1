import { createClient } from "@/lib/supabase/server";
import { notFound } from "next/navigation";
import Link from "next/link";
import { PracticeForm } from "./PracticeForm";

type Props = { params: Promise<{ topicSlug: string }> };

export default async function PracticePage({ params }: Props) {
  const { topicSlug } = await params;
  const supabase = await createClient();

  const { data: topic } = await supabase
    .from("topics")
    .select("id, name, slug")
    .eq("slug", topicSlug)
    .eq("is_active", true)
    .single();

  if (!topic) notFound();

  const { data: questionId, error: rpcError } = await supabase.rpc(
    "get_practice_question",
    { p_topic_id: topic.id }
  );

  let resolvedId: string | null = questionId ?? null;
  if (!resolvedId) {
    const { data: anyQuestion } = await supabase
      .from("questions")
      .select("id, question_text, explanation")
      .eq("topic_id", topic.id)
      .eq("is_active", true)
      .limit(1)
      .maybeSingle();
    if (!anyQuestion) {
      return (
        <main className="container mx-auto max-w-xl p-6">
          <p className="text-slate-600">אין שאלות בנושא זה.</p>
          <Link href="/topics" className="mt-4 inline-block text-sm underline">
            חזרה לנושאים
          </Link>
        </main>
      );
    }
    resolvedId = anyQuestion.id;
  }

  const { data: question } = await supabase
    .from("questions")
    .select("id, question_text, explanation")
    .eq("id", resolvedId)
    .single();

  if (!question) {
    return (
      <main className="container mx-auto max-w-xl p-6">
        <p className="text-slate-600">שאלה לא נמצאה.</p>
        <Link href="/topics" className="mt-4 inline-block text-sm underline">
          חזרה לנושאים
        </Link>
      </main>
    );
  }

  const { data: options } = await supabase
    .from("question_options")
    .select("id, option_text, is_correct")
    .eq("question_id", question.id)
    .order("order_index", { ascending: true });

  return (
    <main className="container mx-auto max-w-xl p-6">
      <p className="mb-2 text-sm text-slate-600">
        <Link href="/topics" className="underline">
          נושאים
        </Link>
        {" / "}
        {topic.name}
      </p>
      <PracticeForm
        questionId={question.id}
        questionText={question.question_text}
        explanation={question.explanation ?? undefined}
        options={options ?? []}
      />
    </main>
  );
}
