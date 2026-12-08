import type { Metadata } from "next";
import { createDish } from "@/app/actions";
import { DishForm } from "@/components/dish-form";

export const metadata: Metadata = { title: "お気に入りを追加" };

export default function NewDishPage() {
  return (
    <>
      <div className="page-header">
        <h1>お気に入りを追加</h1>
      </div>
      <DishForm action={createDish} />
    </>
  );
}
