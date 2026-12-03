"use client";

import { useTransition } from "react";
import { deleteTask, updateTaskStatus } from "@/app/actions";
import { isStatus, STATUSES, type Task } from "@/lib/tasks";
import { useFlash } from "./flash";

// 一覧の各タスクに付くステータス切り替えと削除ボタン
export function TaskActions({ task }: { task: Task }) {
  const [pending, startTransition] = useTransition();
  const flash = useFlash();

  function changeStatus(status: string) {
    if (!isStatus(status)) return;
    startTransition(async () => {
      await updateTaskStatus(task.id, status);
      flash("タスクを更新しました");
    });
  }

  function remove() {
    if (!window.confirm(`「${task.title}」を削除しますか？`)) return;
    startTransition(async () => {
      await deleteTask(task.id);
      flash("タスクを削除しました");
    });
  }

  return (
    <div className="task-actions">
      <select
        className={`status-select status-${task.status}`}
        aria-label="ステータス"
        value={task.status}
        disabled={pending}
        onChange={(e) => changeStatus(e.target.value)}
      >
        {STATUSES.map((s) => (
          <option key={s.value} value={s.value}>
            {s.label}
          </option>
        ))}
      </select>
      <button type="button" className="button button-danger" disabled={pending} onClick={remove}>
        削除
      </button>
    </div>
  );
}
