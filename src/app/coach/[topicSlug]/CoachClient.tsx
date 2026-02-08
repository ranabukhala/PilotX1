"use client";

import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Label } from "@/components/ui/label";
import type { QuizQuestion } from "@/app/api/ai/coach/route";

type CoachMode = "explain" | "quiz" | "plan";

type Props = {
  topicSlug: string;
  topicName: string;
};

function renderMarkdownLike(text: string) {
  return text.split("\n").map((line, i) => {
    const trimmed = line.trim();
    if (trimmed.startsWith("##")) {
      return (
        <h3 key={i} className="mt-4 text-lg font-semibold">
          {trimmed.replace(/^#+\s*/, "")}
        </h3>
      );
    }
    if (trimmed.startsWith("- ") || trimmed.startsWith("* ")) {
      return (
        <li key={i} className="mr-4 list-disc">
          {trimmed.slice(2)}
        </li>
      );
    }
    if (/^\d+\.\s/.test(trimmed)) {
      return (
        <li key={i} className="mr-4 list-decimal">
          {trimmed.replace(/^\d+\.\s/, "")}
        </li>
      );
    }
    return (
      <p key={i} className="mb-2">
        {line}
      </p>
    );
  });
}

export function CoachClient({ topicSlug, topicName }: Props) {
  const [mode, setMode] = useState<CoachMode>("explain");
  const [difficulty, setDifficulty] = useState(3);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [result, setResult] = useState<
    | { mode: "explain" | "plan"; text: string }
    | { mode: "quiz"; questions: QuizQuestion[] }
    | null
  >(null);
  const [quizRevealed, setQuizRevealed] = useState<Record<number, boolean>>({});
  const [quizSelected, setQuizSelected] = useState<Record<number, number>>({});

  async function handleGenerate() {
    setLoading(true);
    setError(null);
    setResult(null);
    setQuizRevealed({});
    setQuizSelected({});
    try {
      const res = await fetch("/api/ai/coach", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          topicSlug,
          mode,
          difficulty: mode === "quiz" ? difficulty : undefined,
        }),
      });
      const json = await res.json().catch(() => ({}));
      if (!res.ok) {
        setError(json?.error ?? "שגיאה");
        return;
      }
      if (json.ok && json.data !== undefined) {
        if (mode === "quiz" && Array.isArray(json.data)) {
          setResult({ mode: "quiz", questions: json.data as QuizQuestion[] });
        } else if (typeof json.data === "string") {
          setResult({
            mode: mode as "explain" | "plan",
            text: json.data,
          });
        }
      }
    } catch {
      setError("שגיאת רשת");
    } finally {
      setLoading(false);
    }
  }

  function handleQuizSelect(qIndex: number, optionIndex: number) {
    setQuizSelected((prev) => ({ ...prev, [qIndex]: optionIndex }));
  }

  function handleQuizReveal(qIndex: number) {
    setQuizRevealed((prev) => ({ ...prev, [qIndex]: true }));
  }

  return (
    <div className="space-y-6">
      <Card>
        <CardHeader>
          <CardTitle className="text-lg">מצב ומאפיינים</CardTitle>
        </CardHeader>
        <CardContent className="space-y-4">
          <div>
            <Label className="mb-2 block">מצב</Label>
            <div className="flex gap-2">
              {(
                [
                  { value: "explain" as const, label: "הסבר" },
                  { value: "quiz" as const, label: "חידון" },
                  { value: "plan" as const, label: "תוכנית 7 ימים" },
                ] as const
              ).map(({ value, label }) => (
                <Button
                  key={value}
                  type="button"
                  variant={mode === value ? "default" : "outline"}
                  size="sm"
                  onClick={() => setMode(value)}
                >
                  {label}
                </Button>
              ))}
            </div>
          </div>
          {mode === "quiz" && (
            <div>
              <Label>
                קושי (1–5): {difficulty}
              </Label>
              <input
                type="range"
                min={1}
                max={5}
                value={difficulty}
                onChange={(e) => setDifficulty(Number(e.target.value))}
                className="mt-1 w-full"
              />
            </div>
          )}
          <Button onClick={handleGenerate} disabled={loading}>
            {loading ? "מייצר..." : "צור תוכן"}
          </Button>
        </CardContent>
      </Card>

      {error && (
        <p className="text-red-600" role="alert">
          {error}
        </p>
      )}

      {result && result.mode === "explain" && (
        <Card>
          <CardHeader>
            <CardTitle className="text-lg">הסבר</CardTitle>
          </CardHeader>
          <CardContent className="whitespace-pre-wrap text-right">
            {renderMarkdownLike(result.text)}
          </CardContent>
        </Card>
      )}

      {result && result.mode === "plan" && (
        <Card>
          <CardHeader>
            <CardTitle className="text-lg">תוכנית 7 ימים</CardTitle>
          </CardHeader>
          <CardContent className="text-right">
            {renderMarkdownLike(result.text)}
          </CardContent>
        </Card>
      )}

      {result && result.mode === "quiz" && result.questions.length > 0 && (
        <Card>
          <CardHeader>
            <CardTitle className="text-lg">חידון</CardTitle>
          </CardHeader>
          <CardContent className="space-y-6">
            {result.questions.map((q, qIndex) => (
              <div key={qIndex} className="rounded-lg border border-slate-200 p-4">
                <p className="mb-3 font-medium">{q.question}</p>
                <div className="space-y-2">
                  {(q.options || []).map((opt, optIndex) => {
                    const selected = quizSelected[qIndex] === optIndex;
                    const revealed = quizRevealed[qIndex];
                    const isCorrect = optIndex === q.correctIndex;
                    return (
                      <label
                        key={optIndex}
                        className={`flex cursor-pointer items-center gap-2 rounded-md border p-3 ${
                          revealed
                            ? isCorrect
                              ? "border-green-600 bg-green-50"
                              : selected && !isCorrect
                                ? "border-red-400 bg-red-50"
                                : "border-slate-200"
                            : "border-slate-200 has-[:checked]:border-slate-900 has-[:checked]:bg-slate-50"
                        }`}
                      >
                        <input
                          type="radio"
                          name={`q-${qIndex}`}
                          checked={selected}
                          onChange={() => handleQuizSelect(qIndex, optIndex)}
                          disabled={revealed}
                          className="h-4 w-4"
                        />
                        <span>{opt}</span>
                      </label>
                    );
                  })}
                </div>
                {quizRevealed[qIndex] ? (
                  <div className="mt-3 rounded bg-slate-100 p-3 text-sm">
                    <p className="font-medium">הסבר:</p>
                    <p>{q.explanation}</p>
                    <p className="mt-2 text-slate-500 text-xs">
                      תרגול מקומי – לא נשמר במערכת בגרסה זו.
                    </p>
                  </div>
                ) : (
                  <Button
                    type="button"
                    variant="outline"
                    size="sm"
                    className="mt-3"
                    onClick={() => handleQuizReveal(qIndex)}
                    disabled={quizSelected[qIndex] === undefined}
                  >
                    הצג תשובה והסבר
                  </Button>
                )}
              </div>
            ))}
          </CardContent>
        </Card>
      )}
    </div>
  );
}
