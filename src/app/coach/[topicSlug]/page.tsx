import { createClient } from "@/lib/supabase/server";
import { notFound } from "next/navigation";
import Link from "next/link";
import { CoachClient } from "./CoachClient";

type Props = { params: Promise<{ topicSlug: string }> };

export default async function CoachPage({ params }: Props) {
  const { topicSlug } = await params;
  const supabase = await createClient();

  const { data: topic } = await supabase
    .from("topics")
    .select("id, name, slug")
    .eq("slug", topicSlug)
    .eq("is_active", true)
    .single();

  if (!topic) notFound();

  return (
    <main className="container mx-auto max-w-2xl p-6">
      <p className="mb-2 text-sm text-slate-600">
        <Link href="/topics" className="underline">
          נושאים
        </Link>
        {" / "}
        <Link href={`/practice/${topic.slug}`} className="underline">
          {topic.name}
        </Link>
        {" / "}
        מאמן AI
      </p>
      <h1 className="mb-6 text-2xl font-bold">מאמן AI — {topic.name}</h1>
      <CoachClient topicSlug={topic.slug} topicName={topic.name} />
    </main>
  );
}
