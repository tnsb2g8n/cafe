"use client";

import { usePathname } from "next/navigation";
import { createContext, use, useEffect, useState } from "react";

// 「タスクを作成しました」などの通知。
// 表示先のパス（path）を覚えておき、そのページを表示したあとで別のページへ移ったら消す
type FlashMessage = { message: string; path: string; shown: boolean };

const FlashContext = createContext<{
  flash: FlashMessage | null;
  setFlash: (flash: FlashMessage | null) => void;
} | null>(null);

export function FlashProvider({ children }: { children: React.ReactNode }) {
  const [flash, setFlash] = useState<FlashMessage | null>(null);
  return <FlashContext value={{ flash, setFlash }}>{children}</FlashContext>;
}

function useFlashContext() {
  const context = use(FlashContext);
  if (!context) throw new Error("FlashProvider が必要です");
  return context;
}

/** 通知を出す関数を返す。pathを省略すると今のページに出す */
export function useFlash() {
  const { setFlash } = useFlashContext();
  const pathname = usePathname();

  return (message: string, path: string = pathname) => setFlash({ message, path, shown: false });
}

export function Flash() {
  const { flash, setFlash } = useFlashContext();
  const pathname = usePathname();
  const onTargetPage = flash?.path === pathname;

  useEffect(() => {
    if (!flash) return;
    if (onTargetPage && !flash.shown) setFlash({ ...flash, shown: true });
    if (!onTargetPage && flash.shown) setFlash(null);
  }, [flash, onTargetPage, setFlash]);

  if (!flash || !onTargetPage) return null;
  return (
    <p className="flash" role="status">
      {flash.message}
    </p>
  );
}
