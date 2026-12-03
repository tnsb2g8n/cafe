"use client";

import { useState, useTransition } from "react";
import { draftTask, type TaskDraft } from "@/app/actions";

const MAX_TEXT_LENGTH = 1000; // Rails側の TaskDraft::MAX_TEXT_LENGTH

type Props = { onDraft: (draft: TaskDraft) => void };

// 自然文のメモから、AIに新規タスクの入力内容を作ってもらう。保存はせずフォームに入れるだけ
export function TaskDraftBox({ onDraft }: Props) {
  const [text, setText] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [pending, startTransition] = useTransition();

  const generate = () => {
    if (!text.trim()) return;
    startTransition(async () => {
      const result = await draftTask(text);
      if (result.ok) {
        setError(null);
        onDraft(result.draft);
      } else {
        setError(result.error);
      }
    });
  };

  return (
    <section className="draft-box" aria-labelledby="draft-heading">
      <h2 id="draft-heading">AIで下書き</h2>
      <div className="draft-input">
        <input
          type="text"
          value={text}
          onChange={(e) => setText(e.currentTarget.value)}
          onKeyDown={(e) => {
            // 変換確定のEnterでは送らない
            if (e.key === "Enter" && !e.nativeEvent.isComposing) {
              e.preventDefault();
              generate();
            }
          }}
          maxLength={MAX_TEXT_LENGTH}
          placeholder="例: 明日までに田中さんに見積もり送る、急ぎ"
          aria-label="タスクのメモ"
          aria-describedby="draft-hint"
        />
        <button type="button" className="button" onClick={generate} disabled={pending || !text.trim()}>
          {pending ? "作成中…" : "下書きを作る"}
        </button>
      </div>
      <p className="hint" id="draft-hint">
        メモからタイトル・詳細・優先度・期限を入力します。内容を確認してから作成してください。
      </p>
      <div aria-live="polite">{error && <p className="errors">{error}</p>}</div>
    </section>
  );
}
