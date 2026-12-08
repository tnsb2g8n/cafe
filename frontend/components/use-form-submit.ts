"use client";

import { useRouter } from "next/navigation";
import { startTransition, useActionState } from "react";
import type { FormResult } from "@/app/actions";
import { useFlash } from "./flash";

/**
 * Server Actionでフォームを送信する。
 * 成功したら通知を出して redirectTo へ移り、失敗したらエラーを返す。
 *
 * <form action> だと送信後にReactがフォームをリセットし、エラー時に入力内容が消えるため、
 * onSubmit から送信して入力内容をそのまま残す。
 */
export function useFormSubmit(action: (formData: FormData) => Promise<FormResult>, redirectTo: string) {
  const router = useRouter();
  const flash = useFlash();

  const [state, dispatch, pending] = useActionState<FormResult | null, FormData>(async (_prev, formData) => {
    const result = await action(formData);
    if (result.ok) {
      flash(result.notice, redirectTo);
      router.push(redirectTo);
    }
    return result;
  }, null);

  const onSubmit = (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    const formData = new FormData(event.currentTarget);
    startTransition(() => dispatch(formData));
  };

  return { errors: state?.ok === false ? state.errors : undefined, onSubmit, pending };
}
