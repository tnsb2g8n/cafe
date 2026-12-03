import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { Suspense } from "react";
import { updateTask } from "@/app/actions";
import { TaskForm } from "@/components/task-form";
import { fetchTask } from "@/lib/api";

export const metadata: Metadata = { title: "タスクの編集" };

export default function EditTaskPage({ params }: PageProps<"/tasks/[id]/edit">) {
  return (
    <>
      <div className="page-header">
        <h1>タスクの編集</h1>
      </div>
      <Suspense fallback={<p className="empty">読み込み中…</p>}>
        <EditTask params={params} />
      </Suspense>
    </>
  );
}

async function EditTask({ params }: Pick<PageProps<"/tasks/[id]/edit">, "params">) {
  const { id } = await params;
  const task = await fetchTask(id);
  if (!task) notFound();

  return <TaskForm task={task} action={updateTask.bind(null, task.id)} />;
}
