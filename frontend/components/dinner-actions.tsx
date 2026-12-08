"use client";

import { usePathname, useRouter } from "next/navigation";
import { useState, useTransition } from "react";
import { decideTonight, deleteDish, deleteMeal } from "@/app/actions";
import { useFlash } from "./flash";

type DecideProps = {
  name: string;
  dishId?: number | null;
  className?: string;
  children?: React.ReactNode;
};

// 「今夜はこれにする」。決めたらトップ（今夜の晩ごはん）へ移る
export function DecideButton({ name, dishId, className = "button button-primary", children }: DecideProps) {
  const [pending, startTransition] = useTransition();
  const [error, setError] = useState<string | null>(null);
  const flash = useFlash();
  const router = useRouter();
  const pathname = usePathname();

  const decide = () => {
    startTransition(async () => {
      const result = await decideTonight({ name, dishId });
      if (!result.ok) {
        setError(result.error);
        return;
      }
      setError(null);
      flash(`今夜の晩ごはんを「${name}」に決めました`, "/");
      if (pathname !== "/") router.push("/");
      window.scrollTo({ top: 0, behavior: "smooth" });
    });
  };

  return (
    <>
      <button type="button" className={className} onClick={decide} disabled={pending}>
        {pending ? "決定中…" : (children ?? "今夜はこれにする")}
      </button>
      {error && (
        <span className="inline-error" role="alert">
          {error}
        </span>
      )}
    </>
  );
}

export function DeleteMealButton({ id, label = "削除", confirm }: { id: number; label?: string; confirm: string }) {
  const [pending, startTransition] = useTransition();
  const flash = useFlash();

  const remove = () => {
    if (!window.confirm(confirm)) return;
    startTransition(async () => {
      const result = await deleteMeal(id);
      flash(result.ok ? "取り消しました" : result.error);
    });
  };

  return (
    <button type="button" className="button button-danger" onClick={remove} disabled={pending}>
      {label}
    </button>
  );
}

export function DeleteDishButton({ id, name }: { id: number; name: string }) {
  const [pending, startTransition] = useTransition();
  const flash = useFlash();

  const remove = () => {
    if (!window.confirm(`「${name}」をお気に入りから削除しますか？（食べた記録は残ります）`)) return;
    startTransition(async () => {
      await deleteDish(id);
      flash("お気に入りから削除しました");
    });
  };

  return (
    <button type="button" className="button button-danger" onClick={remove} disabled={pending}>
      削除
    </button>
  );
}
