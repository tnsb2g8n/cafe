import type { Metadata } from "next";
import { createTask } from "@/app/actions";
import { TaskForm } from "@/components/task-form";

export const metadata: Metadata = { title: "新規タスク" };

export default function NewTaskPage() {
  return (
    <>
      <div className="page-header">
        <h1>新規タスク</h1>
      </div>
      <TaskForm action={createTask} />
    </>
  );
}
