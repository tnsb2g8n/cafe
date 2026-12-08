"use client";

import { startTransition, useActionState, useState } from "react";
import { type SuggestState, suggestDinner } from "@/app/actions";
import {
  answerLabel,
  type DinnerConditions,
  EMPTY_CONDITIONS,
  FREE_TEXT_MAX_LENGTH,
  MAX_COOKING_MINUTES,
  QUESTIONS,
} from "@/lib/dinner";
import { SuggestionCard } from "./suggestion-card";

const INITIAL_STATE: SuggestState = { conditions: EMPTY_CONDITIONS, suggestions: [], shown: [] };

// 選択式の質問のあとに、自由入力（食べたいもの・避けたいもの）の質問が1つ
const LAST_STEP = QUESTIONS.length;
const TOTAL_STEPS = QUESTIONS.length + 1;

function toFormData(answers: DinnerConditions) {
  const formData = new FormData();
  for (const [key, value] of Object.entries(answers)) formData.set(key, value);
  return formData;
}

// 気分や食べたいものを1問ずつ聞いて、AIに今夜の晩ごはんの候補を出してもらう
export function SuggestForm() {
  const [state, dispatch, pending] = useActionState(suggestDinner, INITIAL_STATE);
  const [answers, setAnswers] = useState<DinnerConditions>(EMPTY_CONDITIONS);
  // 答えた質問。未回答の質問では「おまかせ」（空文字）を選択済みに見せない
  const [answered, setAnswered] = useState<ReadonlySet<string>>(new Set());
  const [step, setStep] = useState(0);
  const [phase, setPhase] = useState<"quiz" | "results">("quiz");

  const choose = (key: keyof DinnerConditions, value: string) => {
    setAnswers((prev) => ({ ...prev, [key]: value }));
    setAnswered((prev) => new Set(prev).add(key));
    setStep((s) => s + 1);
  };

  const submit = (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    setPhase("results");
    startTransition(() => dispatch(toFormData(answers)));
  };

  const more = () => {
    const formData = new FormData();
    formData.set("intent", "more");
    startTransition(() => dispatch(formData));
  };

  const restart = () => {
    setStep(0);
    setPhase("quiz");
  };

  return (
    <section aria-labelledby="suggest-heading">
      <h2 id="suggest-heading" className="section-heading">
        AIに提案してもらう
      </h2>
      <p className="hint premise">
        👨‍👩‍👧 大人2人・子供1人分 ／ ⏱ {MAX_COOKING_MINUTES}分以内 ／ 🙆 何も考えずに作れるかんたんメニュー
      </p>

      {phase === "quiz" ? (
        <div className="form-panel quiz">
          <p className="quiz-progress">
            質問 {step + 1} / {TOTAL_STEPS}
          </p>

          {step < LAST_STEP ? (
            <ChoiceQuestion
              key={step}
              index={step}
              selected={answered.has(QUESTIONS[step].key) ? answers[QUESTIONS[step].key] : undefined}
              onChoose={(value) => choose(QUESTIONS[step].key, value)}
            />
          ) : (
            <form onSubmit={submit}>
              <h3 className="quiz-question">ほかに、食べたいもの・避けたいものは？</h3>
              <div className="field">
                <label htmlFor="request">食べたいもの（なくてもOK）</label>
                <input
                  id="request"
                  type="text"
                  autoFocus
                  maxLength={FREE_TEXT_MAX_LENGTH}
                  value={answers.request}
                  onChange={(e) => setAnswers({ ...answers, request: e.currentTarget.value })}
                  placeholder="例: 卵とじ、チーズ系、カレー以外"
                />
              </div>
              <div className="field">
                <label htmlFor="avoid">避けたいもの（なくてもOK）</label>
                <input
                  id="avoid"
                  type="text"
                  maxLength={FREE_TEXT_MAX_LENGTH}
                  value={answers.avoid}
                  onChange={(e) => setAnswers({ ...answers, avoid: e.currentTarget.value })}
                  placeholder="例: えび（アレルギー）、きのこ（子供が苦手）"
                />
              </div>
              <div className="form-actions">
                <button type="submit" className="button button-primary">
                  提案してもらう
                </button>
              </div>
            </form>
          )}

          {step > 0 && (
            <button type="button" className="link-button" onClick={() => setStep((s) => s - 1)}>
              ← 前の質問へ
            </button>
          )}
        </div>
      ) : (
        <>
          <div className="answers">
            <span className="answers-list">
              {QUESTIONS.map((q) => answerLabel(q, answers[q.key])).join("・")}
              {answers.request && `・${answers.request}`}
            </span>
            <button type="button" className="button" onClick={restart} disabled={pending}>
              答え直す
            </button>
          </div>

          <div aria-live="polite">
            {pending && state.suggestions.length === 0 && <p className="empty">考え中…（15秒ほどかかります）</p>}
            {state.error && !pending && (
              <p className="errors suggest-error" role="alert" style={{ whiteSpace: "pre-line" }}>
                {state.error}
              </p>
            )}
          </div>

          {state.suggestions.length > 0 && (
            <>
              <div className={`suggestions ${pending ? "is-pending" : ""}`}>
                {state.suggestions.map((s) => (
                  <SuggestionCard key={`${state.shown.length}-${s.name}`} suggestion={s} />
                ))}
              </div>
              <div className="form-actions more-actions">
                <button type="button" className="button" onClick={more} disabled={pending}>
                  {pending ? "考え中…" : "ほかの案を出す"}
                </button>
              </div>
            </>
          )}
        </>
      )}
    </section>
  );
}

type ChoiceProps = { index: number; selected: string | undefined; onChoose: (value: string) => void };

function ChoiceQuestion({ index, selected, onChoose }: ChoiceProps) {
  const question = QUESTIONS[index];
  const options = [...question.options, { value: "", label: "おまかせ", emoji: "🎲" }];

  return (
    <div role="group" aria-labelledby={`question-${index}`}>
      <h3 className="quiz-question" id={`question-${index}`}>
        {question.question}
      </h3>
      <div className="choices">
        {options.map((option) => (
          <button
            key={option.value}
            type="button"
            className={`choice ${selected === option.value ? "choice-selected" : ""}`}
            aria-pressed={selected === option.value}
            onClick={() => onChoose(option.value)}
          >
            <span className="choice-emoji" aria-hidden="true">
              {option.emoji}
            </span>
            {option.label}
          </button>
        ))}
      </div>
    </div>
  );
}
