import type { Metadata } from "next";
import Link from "next/link";
import { Suspense } from "react";
import { Flash, FlashProvider } from "@/components/flash";
import "./globals.css";

const APP_NAME = "今夜なに食べる？";

export const metadata: Metadata = {
  title: { default: APP_NAME, template: `%s | ${APP_NAME}` },
  applicationName: APP_NAME,
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="ja">
      <body>
        <FlashProvider>
          <header className="site-header">
            <Link href="/" className="site-title">
              🍚 {APP_NAME}
            </Link>
            <nav className="site-nav">
              <Link href="/">今夜の晩ごはん</Link>
              <Link href="/favorites">お気に入り</Link>
              <Link href="/history">履歴</Link>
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
