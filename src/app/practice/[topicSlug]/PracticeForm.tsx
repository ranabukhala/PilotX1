"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";

type Option = { id: string; option_text: string; is_correct: boolean };

type Props = {
  questionId: string;
  questionText: string;
  explanation?: string;
  options: Option[];
};

export function PracticeForm({ questionId, questionText, explanation, options }: Props) {
  const router = useRouter();
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [submitted, setSubmitted] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const startTime = useState(() => Date.now())[0];

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    if (!selectedId || submitted) return;
    setLoading(true);
    setError(null);
    const responseTime = Math.round((Date.now() - startTime) / 1000);
    const selectedOption = options.find((o) => o.id === selectedId);
    const isCorrect = selectedOption?.is_correct ?? false;

    try {
      const res = await fetch("/api/attempt", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          question_id: questionId,
          selected_option_id: selectedId,
          is_correct: isCorrect,
          response_time_seconds: responseTime,
          source: "practice",
        }),
      });
      const data = await res.json().catch(() => ({}));
      if (res.status === 402 && data?.code === "LIMIT_REACHED") {
        setError(data?.message ?? "הגעת למכסה היומית.");
        return;
      }
      if (!res.ok) {
        throw new Error(data?.error ?? "שגיאה בשמירת התשובה");
      }
      setSubmitted(true);
    } catch (err) {
      setError(err instanceof Error ? err.message : "שגיאה");
    } finally {
      setLoading(false);
    }
  }

  if (submitted) {
    return (
      <Card>
        <CardHeader>
          <CardTitle className="text-lg">תשובה נשמרה</CardTitle>
        </CardHeader>
        <CardContent className="space-y-4">
          {explanation && (
            <p className="text-sm text-slate-600">{explanation}</p>
          )}
          <Button onClick={() => router.refresh()}>שאלה הבאה</Button>
        </CardContent>
      </Card>
    );
  }

  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-lg">{questionText}</CardTitle>
      </CardHeader>
      <CardContent>
        <form onSubmit={handleSubmit} className="space-y-4">
          <div className="space-y-2">
            {options.map((opt) => (
              <label
                key={opt.id}
                className="flex cursor-pointer items-center gap-2 rounded-md border border-slate-200 p-3 has-[:checked]:border-slate-900 has-[:checked]:bg-slate-50"
              >
                <input
                  type="radio"
                  name="option"
                  value={opt.id}
                  checked={selectedId === opt.id}
                  onChange={() => setSelectedId(opt.id)}
                  className="h-4 w-4"
                />
                <span>{opt.option_text}</span>
              </label>
            ))}
          </div>
          {error && (
            <p className="text-sm text-red-600" role="alert">
              {error}
            </p>
          )}
          <Button type="submit" disabled={!selectedId || loading}>
            {loading ? "שולח..." : "שלח תשובה"}
          </Button>
        </form>
      </CardContent>
    </Card>
  );
}
