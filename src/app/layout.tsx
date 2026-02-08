import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "PilotX1 — תיאוריה טיסה אולטרה־קל",
  description: "לימוד תיאוריה לטיסה אולטרה־קלית",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="he" dir="rtl">
      <body className="min-h-screen antialiased">{children}</body>
    </html>
  );
}
