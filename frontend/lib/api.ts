// Rails API のクライアント。サーバー（Server Components / Server Actions）からだけ使う。
// ブラウザはRailsに直接アクセスしないので、CORSの設定は不要。
import type { Task, TaskCounts } from "./tasks";

const API_URL = process.env.API_URL ?? "http://localhost:3000";

export class ApiError extends Error {
  constructor(
    public status: number,
    public body: unknown,
  ) {
    super(`Rails API returned ${status}`);
  }
}

export async function apiRequest(
  method: "GET" | "POST" | "PATCH" | "DELETE",
  path: string,
  body?: unknown,
) {
  return fetch(`${API_URL}/api${path}`, {
    method,
    headers: { "Content-Type": "application/json", Accept: "application/json" },
    body: body === undefined ? undefined : JSON.stringify(body),
    cache: "no-store",
  });
}

async function getJson<T>(path: string): Promise<T> {
  const res = await apiRequest("GET", path);
  if (!res.ok) throw new ApiError(res.status, await res.text());
  return res.json();
}

// ai=1 のとき q は自然文として扱われ、Rails側でAIが検索条件に変換する
export type TaskQuery = { q?: string; status?: string; sort?: string; ai?: string };

export type TaskList = { tasks: Task[]; counts: TaskCounts; ai_summary: string | null };

export function fetchTasks(query: TaskQuery) {
  const params = new URLSearchParams();
  for (const [key, value] of Object.entries(query)) {
    if (value) params.set(key, value);
  }
  return getJson<TaskList>(`/tasks?${params}`);
}

// Railsが返した利用者向けのエラーメッセージ（{ error: "..." }）。なければ null
export function apiErrorMessage(e: unknown): string | null {
  if (!(e instanceof ApiError) || typeof e.body !== "string") return null;
  try {
    const json = JSON.parse(e.body);
    return typeof json.error === "string" ? json.error : null;
  } catch {
    return null;
  }
}

export async function fetchTask(id: string): Promise<Task | null> {
  try {
    return await getJson<Task>(`/tasks/${encodeURIComponent(id)}`);
  } catch (e) {
    if (e instanceof ApiError && e.status === 404) return null;
    throw e;
  }
}
