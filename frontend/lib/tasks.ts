// タスクの型と表示用ラベル（サーバー・クライアント共通）

export const STATUSES = [
  { value: "todo", label: "未着手" },
  { value: "doing", label: "進行中" },
  { value: "done", label: "完了" },
] as const;

export const PRIORITIES = [
  { value: "low", label: "低" },
  { value: "medium", label: "中" },
  { value: "high", label: "高" },
] as const;

export const SORTS = [
  { value: "created", label: "作成日が新しい順" },
  { value: "due", label: "期限が近い順" },
  { value: "priority", label: "優先度が高い順" },
] as const;

export type Status = (typeof STATUSES)[number]["value"];
export type Priority = (typeof PRIORITIES)[number]["value"];

export type Task = {
  id: number;
  title: string;
  description: string | null;
  status: Status;
  priority: Priority;
  due_on: string | null; // YYYY-MM-DD
  overdue: boolean;
  created_at: string;
  updated_at: string;
};

export type TaskCounts = Record<Status, number>;

export const MAX_BULK_TASKS = 20;
export const MAX_PROMPT_LENGTH = 2000;

export function statusLabel(status: Status) {
  return STATUSES.find((s) => s.value === status)?.label ?? status;
}

export function priorityLabel(priority: Priority) {
  return PRIORITIES.find((p) => p.value === priority)?.label ?? priority;
}

export function isStatus(value: unknown): value is Status {
  return STATUSES.some((s) => s.value === value);
}

export function formatDate(isoDate: string) {
  return isoDate.replaceAll("-", "/");
}
