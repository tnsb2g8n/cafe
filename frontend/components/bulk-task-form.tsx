"use client";

import Link from "next/link";
import { createBulkTasks } from "@/app/actions";
import { MAX_BULK_TASKS, PRIORITIES } from "@/lib/tasks";
import { FormErrors } from "./form-errors";
import { useFormSubmit } from "./use-form-submit";

export function BulkTaskForm() {
  const { errors, onSubmit, pending } = useFormSubmit(createBulkTasks);

  return (
    <form onSubmit={onSubmit} className="task-form">
      <FormErrors errors={errors} />

      <div className="field">
        <label htmlFor="titles">タイトル</label>
        <textarea
          id="titles"
          name="titles"
          rows={8}
          required
          autoFocus
          placeholder="1行に1つずつタイトルを入力"
          aria-describedby="titles-hint"
        />
        <p className="hint" id="titles-hint">
          1行が1つのタスクになります（最大{MAX_BULK_TASKS}件）。すべて「未着手」で登録されます。
        </p>
      </div>

      <div className="field-row">
        <div className="field">
          <label htmlFor="priority">優先度</label>
          <select id="priority" name="priority" defaultValue="medium">
            {PRIORITIES.map((p) => (
              <option key={p.value} value={p.value}>
                {p.label}
              </option>
            ))}
          </select>
        </div>
        <div className="field">
          <label htmlFor="due_on">期限</label>
          <input id="due_on" name="due_on" type="date" />
        </div>
      </div>

      <div className="form-actions">
        <button type="submit" className="button button-primary" disabled={pending}>
          まとめて作成する
        </button>
        <Link href="/" className="button">
          キャンセル
        </Link>
      </div>
    </form>
  );
}
