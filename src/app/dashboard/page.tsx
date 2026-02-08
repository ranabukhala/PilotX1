import { createClient } from "@/lib/supabase/server";
import { redirect } from "next/navigation";
import Link from "next/link";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";

export default async function DashboardPage() {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) redirect("/login?next=/dashboard");

  const { data: stats, error } = await supabase
    .from("user_topic_stats")
    .select(
      `
      total_attempts,
      correct_attempts,
      avg_time_seconds,
      last_practiced_at,
      topic:topics (name, slug)
    `
    )
    .eq("user_id", user.id)
    .order("last_practiced_at", { ascending: false });

  if (error) {
    return (
      <main className="container mx-auto p-6">
        <p className="text-red-600">שגיאה: {error.message}</p>
      </main>
    );
  }

  return (
    <main className="container mx-auto max-w-2xl p-6">
      <h1 className="mb-6 text-2xl font-bold">לוח בקרה</h1>
      <p className="mb-6 text-slate-600">
        סיכום התקדמות לפי נושא (דיוק, זמן ממוצע, סה״כ ניסיונות).
      </p>
      <div className="flex flex-col gap-4">
        {!stats?.length ? (
          <p className="text-slate-600">עדיין אין נתונים. התחל לתרגל בנושאים.</p>
        ) : (
          stats.map((row: { total_attempts: number; correct_attempts: number; avg_time_seconds: number | null; last_practiced_at: string | null; topic: { name: string; slug: string } | null }) => {
            const topic = row.topic;
            const accuracy =
              row.total_attempts > 0
                ? Math.round((row.correct_attempts / row.total_attempts) * 100)
                : 0;
            return (
              <Card key={topic?.slug ?? "unknown"}>
                <CardHeader className="pb-2">
                  <CardTitle className="text-lg">{topic?.name ?? "—"}</CardTitle>
                </CardHeader>
                <CardContent className="space-y-1 text-sm">
                  <p>דיוק: {accuracy}%</p>
                  <p>סה״כ ניסיונות: {row.total_attempts}</p>
                  {row.avg_time_seconds != null && (
                    <p>זמן ממוצע: {Number(row.avg_time_seconds).toFixed(1)} שניות</p>
                  )}
                  {row.last_practiced_at && (
                    <p className="text-slate-500">
                      תרגול אחרון:{" "}
                      {new Date(row.last_practiced_at).toLocaleDateString("he-IL")}
                    </p>
                  )}
                  {topic?.slug && (
                    <Link
                      href={`/practice/${topic.slug}`}
                      className="mt-2 inline-block text-sm font-medium underline"
                    >
                      המשך תרגול
                    </Link>
                  )}
                </CardContent>
              </Card>
            );
          })
        )}
      </div>
      <p className="mt-6">
        <Link href="/topics" className="text-sm text-slate-600 underline">
          לנושאים
        </Link>
      </p>
    </main>
  );
}
