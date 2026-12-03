import type { Metadata } from "next";
import { BulkTaskForm } from "@/components/bulk-task-form";

export const metadata: Metadata = { title: "タスクをまとめて追加" };

export default function BulkTasksPage() {
  return (
    <>
      <div className="page-header">
        <h1>タスクをまとめて追加</h1>
      </div>
      <BulkTaskForm />
    </>
  );
}
