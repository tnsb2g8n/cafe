import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { Suspense } from "react";
import { updateDish } from "@/app/actions";
import { DishForm } from "@/components/dish-form";
import { fetchDish } from "@/lib/api";

export const metadata: Metadata = { title: "お気に入りの編集" };

export default function EditDishPage({ params }: PageProps<"/favorites/[id]/edit">) {
  return (
    <>
      <div className="page-header">
        <h1>お気に入りの編集</h1>
      </div>
      <Suspense fallback={<p className="empty">読み込み中…</p>}>
        <EditDish params={params} />
      </Suspense>
    </>
  );
}

async function EditDish({ params }: Pick<PageProps<"/favorites/[id]/edit">, "params">) {
  const { id } = await params;
  const dish = await fetchDish(id);
  if (!dish) notFound();

  return <DishForm dish={dish} action={updateDish.bind(null, dish.id)} />;
}
