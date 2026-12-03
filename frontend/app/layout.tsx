import type { Metadata } from "next";
import Link from "next/link";
import { Suspense } from "react";
import { Flash, FlashProvider } from "@/components/flash";
import "./globals.css";

export const metadata: Metadata = {
  title: { default: "Task Manager", template: "%s" },
  applicationName: "Task Manager",
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="ja">
      <body>
        <FlashProvider>
          <header className="site-header">
            <Link href="/" className="site-title">
              Task Manager
            </Link>
            <nav className="site-nav">
              <Link href="/">タスク</Link>
              <Link href="/assistant">AIアシスタント</Link>
            </nav>
          </header>

          <main className="container">
            <Suspense fallback={null}>
              <Flash />
            </Suspense>
            {children}
          </main>
        </FlashProvider>
      </body>
    </html>
  );
}
