"use client";

import Link from "next/link";
import { useActionState } from "react";
import { type AssistantResult, type AssistantState, runAssistant } from "@/app/actions";
import { MAX_PROMPT_LENGTH } from "@/lib/tasks";

const INITIAL_STATE: AssistantState = { turns: [] };

// AIアシスタントとの会話。前のやりとりを踏まえて続けて指示できる
export function AssistantForm() {
  const [state, formAction, pending] = useActionState(runAssistant, INITIAL_STATE);
  const hasConversation = state.turns.length > 0;

  return (
    <>
      {hasConversation && (
        <ol className="assistant-log" aria-label="会話">
          {state.turns.map((turn, i) => (
            <li key={i}>
              <p className="assistant-prompt">{turn.prompt}</p>
              <AssistantResultView result={turn.result} />
            </li>
          ))}
        </ol>
      )}

      <form action={formAction} className="task-form">
        <div className="field">
          <label htmlFor="prompt">{hasConversation ? "続けて指示する" : "やってほしいこと"}</label>
          <textarea
            id="prompt"
            name="prompt"
            rows={hasConversation ? 2 : 4}
            required
            autoFocus
            maxLength={MAX_PROMPT_LENGTH}
            aria-describedby="prompt-hint"
            placeholder={
              hasConversation
                ? "例: それも優先度を高にして"
                : "例: 来週金曜のリリースに向けて必要なタスクを洗い出して登録して"
            }
            defaultValue={state.error?.prompt ?? ""}
          />
          <p className="hint" id="prompt-hint">
            タスクの検索・作成・更新ができます（削除はできません）。前のやりとりを踏まえて続けて話せます。
          </p>
        </div>

        <div className="form-actions">
          <button type="submit" className="button button-primary" disabled={pending}>
            {pending ? "実行中…" : "送信する"}
          </button>
          {hasConversation && (
            <button type="submit" name="intent" value="reset" className="button" formNoValidate disabled={pending}>
              新しい会話
            </button>
          )}
        </div>
      </form>

      <div aria-live="polite">
        {state.error && <p className="errors assistant-error">{state.error.message}</p>}
      </div>
    </>
  );
}

function AssistantResultView({ result }: { result: AssistantResult }) {
  const paragraphs = (result.text.trim() || "（回答はありませんでした）").split(/\n{2,}/);

  return (
    <section className="assistant-result">
      <div className="assistant-text">
        {paragraphs.map((paragraph, i) => (
          <p key={i} style={{ whiteSpace: "pre-line" }}>
            {paragraph}
          </p>
        ))}
      </div>

      {result.actions.length > 0 && (
        <>
          <h2>行った変更（{result.actions.length}件）</h2>
          <ul className="assistant-actions">
            {result.actions.map((action, i) => (
              <li key={i}>
                <span className="badge">{action.kind === "created" ? "作成" : "更新"}</span>{" "}
                <Link href={`/tasks/${action.task.id}/edit`}>{action.task.title}</Link>
                {action.changes.length > 0 && <span className="hint">（{action.changes.join("・")}）</span>}
              </li>
            ))}
          </ul>
          <p>
            <Link href="/">タスク一覧で確認する</Link>
          </p>
        </>
      )}
    </section>
  );
}
