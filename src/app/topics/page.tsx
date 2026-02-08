import Link from "next/link";
import { createClient } from "@/lib/supabase/server";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";

export default async function TopicsPage() {
  const supabase = await createClient();
  const { data: topics, error } = await supabase
    .from("topics")
    .select("id, slug, name, description")
    .eq("is_active", true)
    .order("order_index", { ascending: true });

  if (error) {
    return (
      <main className="container mx-auto p-6">
        <p className="text-red-600">שגיאה בטעינת נושאים: {error.message}</p>
      </main>
    );
  }

  return (
    <main className="container mx-auto max-w-2xl p-6">
      <h1 className="mb-6 text-2xl font-bold">נושאים לתרגול</h1>
      <div className="flex flex-col gap-4">
        {!topics?.length ? (
          <p className="text-slate-600">אין נושאים כרגע.</p>
        ) : (
          topics.map((topic) => (
            <Card key={topic.id}>
              <CardHeader className="pb-2">
                <CardTitle className="text-lg">{topic.name}</CardTitle>
              </CardHeader>
              {topic.description && (
                <CardContent className="pt-0 text-sm text-slate-600">
                  {topic.description}
                </CardContent>
              )}
              <CardContent className="flex gap-2 pt-0">
                <Button asChild>
                  <Link href={`/practice/${topic.slug}`}>תרגל</Link>
                </Button>
                <Button asChild variant="outline">
                  <Link href={`/coach/${topic.slug}`}>מאמן AI</Link>
                </Button>
              </CardContent>
            </Card>
          ))
        )}
      </div>
      <p className="mt-6">
        <Link href="/dashboard" className="text-sm text-slate-600 underline">
          לוח בקרה
        </Link>
      </p>
    </main>
  );
}
