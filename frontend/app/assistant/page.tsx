import type { Metadata } from "next";
import { AssistantForm } from "@/components/assistant-form";

export const metadata: Metadata = { title: "AIアシスタント" };

export default function AssistantPage() {
  return (
    <>
      <div className="page-header">
        <h1>AIアシスタント</h1>
      </div>
      <AssistantForm />
    </>
  );
}
