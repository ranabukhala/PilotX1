import Link from "next/link";
import { Button } from "@/components/ui/button";

export default function HomePage() {
  return (
    <main className="flex min-h-screen flex-col items-center justify-center gap-8 p-6">
      <h1 className="text-3xl font-bold">PilotX1</h1>
      <p className="text-center text-slate-600">
        פלטפורמה ללימוד תיאוריה לטיסה אולטרה־קלית
      </p>
      <div className="flex gap-4">
        <Button asChild>
          <Link href="/topics">התחל לתרגל</Link>
        </Button>
        <Button variant="outline" asChild>
          <Link href="/login">התחברות</Link>
        </Button>
      </div>
    </main>
  );
}
