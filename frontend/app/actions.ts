"use server";

import { refresh } from "next/cache";
import { ApiError, apiRequest } from "@/lib/api";
import type { Priority, Status } from "@/lib/tasks";

// フォーム送信の結果
export type FormResult = { ok: true; notice: string } | { ok: false; errors: string[] };

const TASK_FIELDS = ["title", "description", "status", "priority", "due_on"];
const BULK_FIELDS = ["titles", "priority", "due_on"];

function pick(formData: FormData, fields: string[]) {
  return Object.fromEntries(fields.map((f) => [f, String(formData.get(f) ?? "")]));
}

async function submit(
  method: "POST" | "PATCH",
  path: string,
  body: unknown,
  notice: (json: Record<string, unknown>) => string,
): Promise<FormResult> {
  const res = await apiRequest(method, path, body);
  const json = await res.json().catch(() => ({}));

  if (res.ok) return { ok: true, notice: notice(json) };
  if (res.status === 422) return { ok: false, errors: json.errors ?? [] };
  throw new ApiError(res.status, json);
}

export async function createTask(formData: FormData) {
  const task = pick(formData, TASK_FIELDS);
  return submit("POST", "/tasks", { task }, () => "タスクを作成しました");
}

export async function updateTask(id: number, formData: FormData) {
  const task = pick(formData, TASK_FIELDS);
  return submit("PATCH", `/tasks/${id}`, { task }, () => "タスクを更新しました");
}

export async function createBulkTasks(formData: FormData) {
  const bulk = pick(formData, BULK_FIELDS);
  return submit(
    "POST",
    "/bulk_tasks",
    { bulk_task: bulk },
    (json) => `${json.created_count}件のタスクを作成しました`,
  );
}

export async function updateTaskStatus(id: number, status: Status) {
  const res = await apiRequest("PATCH", `/tasks/${id}`, { task: { status } });
  if (!res.ok) throw new ApiError(res.status, await res.text());
  refresh();
}

export async function deleteTask(id: number) {
  const res = await apiRequest("DELETE", `/tasks/${id}`);
  if (!res.ok && res.status !== 404) throw new ApiError(res.status, await res.text());
  refresh();
}

export type AssistantResult = {
  text: string;
  actions: {
    kind: "created" | "updated";
    task: { id: number; title: string };
    changes: string[];
  }[];
  // 次のリクエストで会話の履歴として送り返す、この回答の内容（行った変更の記録つき）
  history_content: string;
};

// AIアシスタントとの会話の1往復
export type AssistantTurn = { prompt: string; result: AssistantResult };

export type AssistantState = {
  turns: AssistantTurn[];
  // 失敗したときのエラーと、そのときの指示（入力欄に残す）
  error?: { prompt: string; message: string };
};

// Rails側の上限（TaskAgent::MAX_HISTORY_MESSAGES）に合わせ、履歴として送るのは直近10往復まで
const MAX_HISTORY_TURNS = 10;

export async function runAssistant(prev: AssistantState, formData: FormData): Promise<AssistantState> {
  if (formData.get("intent") === "reset") return { turns: [] };

  const prompt = String(formData.get("prompt") ?? "");
  const history = prev.turns.slice(-MAX_HISTORY_TURNS).flatMap((turn) => [
    { role: "user", content: turn.prompt },
    { role: "assistant", content: turn.result.history_content },
  ]);

  try {
    const res = await apiRequest("POST", "/assistant", { prompt, history });
    const json = await res.json();
    if (res.ok) return { turns: [...prev.turns, { prompt, result: json }] };
    return { turns: prev.turns, error: { prompt, message: json.error ?? `エラーが発生しました（${res.status}）。` } };
  } catch {
    return {
      turns: prev.turns,
      error: { prompt, message: "サーバーに接続できませんでした。しばらくしてからもう一度お試しください。" },
    };
  }
}

// AIが作った新規タスクの入力内容
export type TaskDraft = {
  title: string;
  description: string | null;
  priority: Priority | null;
  due_on: string | null;
};

export type DraftResult = { ok: true; draft: TaskDraft } | { ok: false; error: string };

export async function draftTask(text: string): Promise<DraftResult> {
  try {
    const res = await apiRequest("POST", "/task_drafts", { text });
    const json = await res.json();
    if (res.ok) return { ok: true, draft: json };
    return { ok: false, error: json.error ?? `エラーが発生しました（${res.status}）。` };
  } catch {
    return { ok: false, error: "サーバーに接続できませんでした。しばらくしてからもう一度お試しください。" };
  }
}
