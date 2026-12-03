"use client";

import Link from "next/link";
import { useState } from "react";
import type { FormResult, TaskDraft } from "@/app/actions";
import { PRIORITIES, STATUSES, type Task } from "@/lib/tasks";
import { FormErrors } from "./form-errors";
import { TaskDraftBox } from "./task-draft-box";
import { useFormSubmit } from "./use-form-submit";

type Props = {
  task?: Task;
  action: (formData: FormData) => Promise<FormResult>;
};

export function TaskForm({ task, action }: Props) {
  const { errors, onSubmit, pending } = useFormSubmit(action);
  // AIの下書き（新規作成のときだけ）。入力欄は defaultValue なので、
  // 下書きを受け取るたびに form の key を変えて、下書きの値で作り直す
  const [draft, setDraft] = useState<{ fields: TaskDraft; version: number } | null>(null);
  const initial = {
    title: draft?.fields.title ?? task?.title ?? "",
    description: draft?.fields.description ?? task?.description ?? "",
    status: task?.status ?? "todo",
    priority: draft?.fields.priority ?? task?.priority ?? "medium",
    due_on: draft?.fields.due_on ?? task?.due_on ?? "",
  };

  return (
    <>
      {!task && (
        <TaskDraftBox onDraft={(fields) => setDraft((prev) => ({ fields, version: (prev?.version ?? 0) + 1 }))} />
      )}

      <form key={draft?.version ?? 0} onSubmit={onSubmit} className="task-form">
        <FormErrors errors={errors} />

        <div className="field">
          <label htmlFor="title">タイトル</label>
          <input id="title" name="title" type="text" required maxLength={100} autoFocus defaultValue={initial.title} />
        </div>

        <div className="field">
          <label htmlFor="description">詳細</label>
          <textarea id="description" name="description" rows={5} defaultValue={initial.description} />
        </div>

        <div className="field-row">
          <div className="field">
            <label htmlFor="status">ステータス</label>
            <select id="status" name="status" defaultValue={initial.status}>
              {STATUSES.map((s) => (
                <option key={s.value} value={s.value}>
                  {s.label}
                </option>
              ))}
            </select>
          </div>
          <div className="field">
            <label htmlFor="priority">優先度</label>
            <select id="priority" name="priority" defaultValue={initial.priority}>
              {PRIORITIES.map((p) => (
                <option key={p.value} value={p.value}>
                  {p.label}
                </option>
              ))}
            </select>
          </div>
          <div className="field">
            <label htmlFor="due_on">期限</label>
            <input id="due_on" name="due_on" type="date" defaultValue={initial.due_on} />
          </div>
        </div>

        <div className="form-actions">
          <button type="submit" className="button button-primary" disabled={pending}>
            {task ? "更新する" : "作成する"}
          </button>
          <Link href="/" className="button">
            キャンセル
          </Link>
        </div>
      </form>
    </>
  );
}
