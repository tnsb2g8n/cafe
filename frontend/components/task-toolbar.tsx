"use client";

import Form from "next/form";
import { useState } from "react";
import { SORTS } from "@/lib/tasks";

type Props = { q?: string; status?: string; sort?: string; ai?: boolean };

// 検索語と並び順。並び順は選んだ時点で反映する。
// 「AIで検索」をオンにすると、検索語を自然文として解釈して絞り込む
export function TaskToolbar({ q, status, sort, ai = false }: Props) {
  const [aiEnabled, setAiEnabled] = useState(ai);

  return (
    <Form action="/" className="toolbar">
      {status && <input type="hidden" name="status" value={status} />}
      <input
        type="search"
        name="q"
        defaultValue={q}
        maxLength={aiEnabled ? 200 : undefined}
        placeholder={aiEnabled ? "例: 来週までの優先度が高い未完了タスク" : "タイトル・詳細を検索"}
        aria-label="検索"
      />
      <label className="toolbar-toggle">
        <input
          type="checkbox"
          name="ai"
          value="1"
          checked={aiEnabled}
          onChange={(e) => setAiEnabled(e.currentTarget.checked)}
        />
        AIで検索
      </label>
      <select
        name="sort"
        defaultValue={sort ?? "created"}
        aria-label="並び順"
        onChange={(e) => e.currentTarget.form?.requestSubmit()}
      >
        {SORTS.map((s) => (
          <option key={s.value} value={s.value}>
            {s.label}
          </option>
        ))}
      </select>
      <button type="submit" className="button">
        検索
      </button>
    </Form>
  );
}
