// Rails API のクライアント。サーバー（Server Components / Server Actions）からだけ使う。
// ブラウザはRailsに直接アクセスしないので、CORSの設定は不要。
import type { Dish, Meal } from "./dinner";

const API_URL = process.env.API_URL ?? "http://localhost:3000";
// 本番ではRails側と同じ値を設定する。Railsは API_TOKEN を知っている呼び出し元だけを受け付ける
const API_TOKEN = process.env.API_TOKEN;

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
    headers: {
      "Content-Type": "application/json",
      Accept: "application/json",
      ...(API_TOKEN ? { Authorization: `Bearer ${API_TOKEN}` } : {}),
    },
    body: body === undefined ? undefined : JSON.stringify(body),
    cache: "no-store",
  });
}

async function getJson<T>(path: string): Promise<T> {
  const res = await apiRequest("GET", path);
  if (!res.ok) throw new ApiError(res.status, await res.text());
  return res.json();
}

export function fetchDishes() {
  return getJson<Dish[]>("/dishes");
}

export async function fetchDish(id: string): Promise<Dish | null> {
  try {
    return await getJson<Dish>(`/dishes/${encodeURIComponent(id)}`);
  } catch (e) {
    if (e instanceof ApiError && e.status === 404) return null;
    throw e;
  }
}

// today: Railsのタイムゾーンでの今日（YYYY-MM-DD）
export type MealList = { meals: Meal[]; today: string };

export function fetchMeals() {
  return getJson<MealList>("/meals");
}
