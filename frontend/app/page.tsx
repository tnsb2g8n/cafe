import type { Metadata } from "next";
import Link from "next/link";
import { Suspense } from "react";
import { TaskActions } from "@/components/task-actions";
import { TaskToolbar } from "@/components/task-toolbar";
import { apiErrorMessage, fetchTasks, type TaskList, type TaskQuery } from "@/lib/api";
import { formatDate, priorityLabel, STATUSES, type Task } from "@/lib/tasks";

export const metadata: Metadata = { title: "タスク一覧" };

export default function TasksPage({ searchParams }: PageProps<"/">) {
  return (
    <>
      <div className="page-header">
        <h1>タスク</h1>
        <div className="header-actions">
          <Link href="/tasks/bulk" className="button">
            まとめて追加
          </Link>
          <Link href="/tasks/new" className="button button-primary">
            ＋ 新規タスク
          </Link>
        </div>
      </div>

      <Suspense fallback={<p className="empty">読み込み中…</p>}>
        <TaskBrowser searchParams={searchParams} />
      </Suspense>
    </>
  );
}

function first(value: string | string[] | undefined) {
  return Array.isArray(value) ? value[0] : value;
}

async function TaskBrowser({ searchParams }: Pick<PageProps<"/">, "searchParams">) {
  const params = await searchParams;
  const query: TaskQuery = {
    q: first(params.q),
    status: first(params.status),
    sort: first(params.sort),
    ai: first(params.ai) ? "1" : undefined,
  };

  let list: TaskList;
  try {
    list = await fetchTasks(query);
  } catch (e) {
    // AI検索の失敗（APIキー未設定・上限など）は画面内で伝え、検索し直せるようにする
    const message = query.ai && query.q ? apiErrorMessage(e) : null;
    if (!message) throw e;
    return (
      <>
        <TaskToolbar q={query.q} status={query.status} sort={query.sort} ai={Boolean(query.ai)} />
        <p className="errors" role="alert">
          {message}
        </p>
      </>
    );
  }

  const { tasks, counts, ai_summary: aiSummary } = list;
  const total = Object.values(counts).reduce((a, b) => a + b, 0);

  // 絞り込み条件を保ったまま一覧へのリンクを作る
  const hrefWith = (overrides: TaskQuery) => {
    const next = new URLSearchParams();
    for (const [key, value] of Object.entries({ ...query, ...overrides })) {
      if (value) next.set(key, value);
    }
    const qs = next.toString();
    return qs ? `/?${qs}` : "/";
  };

  return (
    <>
      <nav className="tabs">
        <Link href={hrefWith({ status: undefined })} className={`tab ${query.status ? "" : "active"}`}>
          すべて <span className="count">{total}</span>
        </Link>
        {STATUSES.map((s) => (
          <Link
            key={s.value}
            href={hrefWith({ status: s.value })}
            className={`tab ${query.status === s.value ? "active" : ""}`}
          >
            {s.label} <span className="count">{counts[s.value] ?? 0}</span>
          </Link>
        ))}
      </nav>

      <TaskToolbar q={query.q} status={query.status} sort={query.sort} ai={Boolean(query.ai)} />

      {aiSummary && (
        <p className="ai-summary">
          <span className="badge">AIの解釈</span> {aiSummary}
        </p>
      )}

      {tasks.length > 0 ? (
        <ul className="task-list">
          {tasks.map((task) => (
            <TaskItem key={task.id} task={task} />
          ))}
        </ul>
      ) : (
        <p className="empty">該当するタスクはありません。</p>
      )}
    </>
  );
}

function truncate(text: string, length: number) {
  const chars = Array.from(text);
  return chars.length > length ? `${chars.slice(0, length - 3).join("")}...` : text;
}

function TaskItem({ task }: { task: Task }) {
  return (
    <li className={`task ${task.status === "done" ? "task-done" : ""}`} id={`task_${task.id}`}>
      <div className="task-main">
        <div className="task-title">
          <Link href={`/tasks/${task.id}/edit`}>{task.title}</Link>
          <span className={`badge priority-${task.priority}`}>優先度 {priorityLabel(task.priority)}</span>
        </div>
        {task.description && <p className="task-description">{truncate(task.description, 120)}</p>}
        {task.due_on && (
          <p className={`task-due ${task.overdue ? "overdue" : ""}`}>
            期限 {formatDate(task.due_on)}
            {task.overdue && "（期限切れ）"}
          </p>
        )}
      </div>

      <TaskActions task={task} />
    </li>
  );
}
