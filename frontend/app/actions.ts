"use server";

import { refresh } from "next/cache";
import { ApiError, apiRequest } from "@/lib/api";
import type { DinnerConditions, Suggestion } from "@/lib/dinner";

// フォーム送信の結果
export type FormResult = { ok: true; notice: string } | { ok: false; errors: string[] };

// 画面に出せるエラーメッセージ付きの結果
export type ActionResult = { ok: true } | { ok: false; error: string };

const DISH_FIELDS = ["name", "genre", "cooking_minutes", "description", "ingredients", "steps"];
const CONDITION_FIELDS = ["mood", "main", "genre", "style", "request", "avoid"] as const;

const CONNECTION_ERROR = "サーバーに接続できませんでした。しばらくしてからもう一度お試しください。";

function pick(formData: FormData, fields: readonly string[]) {
  return Object.fromEntries(fields.map((f) => [f, String(formData.get(f) ?? "")]));
}

// Railsのエラー（{ error } か 422 の { errors }）を1つのメッセージにする
function errorMessage(status: number, json: { error?: string; errors?: string[] }) {
  return json.error ?? json.errors?.join("\n") ?? `エラーが発生しました（${status}）。`;
}

async function send(method: "POST" | "DELETE", path: string, body?: unknown): Promise<ActionResult> {
  try {
    const res = await apiRequest(method, path, body);
    if (res.ok) return { ok: true };
    return { ok: false, error: errorMessage(res.status, await res.json().catch(() => ({}))) };
  } catch {
    return { ok: false, error: CONNECTION_ERROR };
  }
}

// ---- お気に入り ----

async function submitDish(method: "POST" | "PATCH", path: string, formData: FormData, notice: string) {
  const res = await apiRequest(method, path, { dish: pick(formData, DISH_FIELDS) });
  const json = await res.json().catch(() => ({}));

  if (res.ok) return { ok: true, notice } satisfies FormResult;
  if (res.status === 422) return { ok: false, errors: json.errors ?? [] } satisfies FormResult;
  throw new ApiError(res.status, json);
}

export async function createDish(formData: FormData): Promise<FormResult> {
  return submitDish("POST", "/dishes", formData, "お気に入りに追加しました");
}

export async function updateDish(id: number, formData: FormData): Promise<FormResult> {
  return submitDish("PATCH", `/dishes/${id}`, formData, "お気に入りを更新しました");
}

export async function deleteDish(id: number) {
  const res = await apiRequest("DELETE", `/dishes/${id}`);
  if (!res.ok && res.status !== 404) throw new ApiError(res.status, await res.text());
  refresh();
}

// AIの提案をお気に入りに保存する。保存したお気に入りのidを返す
export async function saveFavorite(
  suggestion: Suggestion,
): Promise<{ ok: true; dishId: number } | { ok: false; error: string }> {
  const { name, genre, cooking_minutes, description, ingredients, steps } = suggestion;
  try {
    const res = await apiRequest("POST", "/dishes", {
      dish: { name, genre, cooking_minutes, description, ingredients, steps },
    });
    const json = await res.json().catch(() => ({}));
    if (res.ok) return { ok: true, dishId: json.id };
    return { ok: false, error: errorMessage(res.status, json) };
  } catch {
    return { ok: false, error: CONNECTION_ERROR };
  }
}

// ---- 今夜の晩ごはん・履歴 ----

// 今夜の晩ごはんを決める（すでに決まっていれば置き換える）
export async function decideTonight(meal: { name: string; dishId?: number | null }) {
  const result = await send("POST", "/meals", { meal: { name: meal.name, dish_id: meal.dishId ?? null } });
  if (result.ok) refresh();
  return result;
}

export async function deleteMeal(id: number) {
  const result = await send("DELETE", `/meals/${id}`);
  if (result.ok) refresh();
  return result;
}

// ---- AIの提案 ----

export type SuggestState = {
  conditions: DinnerConditions;
  suggestions: Suggestion[];
  // これまでに提案されたメニュー名（「ほかの案」で同じものを出さないため）
  shown: string[];
  error?: string;
};

const MAX_EXCLUDES = 20; // Rails側の DinnerConditions::MAX_EXCLUDES

// intent=more のときは前回と同じ条件で、まだ出ていない候補を頼む
export async function suggestDinner(prev: SuggestState, formData: FormData): Promise<SuggestState> {
  const more = formData.get("intent") === "more";
  const conditions = more ? prev.conditions : (pick(formData, CONDITION_FIELDS) as DinnerConditions);
  const exclude = more ? prev.shown.slice(-MAX_EXCLUDES) : [];

  try {
    const res = await apiRequest("POST", "/suggestions", { conditions: { ...conditions, exclude } });
    const json = await res.json().catch(() => ({}));
    if (!res.ok) return { ...prev, conditions, error: errorMessage(res.status, json) };

    const suggestions: Suggestion[] = json.suggestions;
    const names = suggestions.map((s) => s.name);
    return { conditions, suggestions, shown: more ? [...prev.shown, ...names] : names };
  } catch {
    return { ...prev, conditions, error: CONNECTION_ERROR };
  }
}
