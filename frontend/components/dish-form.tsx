"use client";

import Link from "next/link";
import type { FormResult } from "@/app/actions";
import { DISH_NAME_MAX_LENGTH, type Dish, GENRES } from "@/lib/dinner";
import { FormErrors } from "./form-errors";
import { useFormSubmit } from "./use-form-submit";

type Props = {
  dish?: Dish;
  action: (formData: FormData) => Promise<FormResult>;
};

export function DishForm({ dish, action }: Props) {
  const { errors, onSubmit, pending } = useFormSubmit(action, "/favorites");

  return (
    <form onSubmit={onSubmit} className="form-panel">
      <FormErrors errors={errors} />

      <div className="field">
        <label htmlFor="name">料理名</label>
        <input
          id="name"
          name="name"
          type="text"
          required
          maxLength={DISH_NAME_MAX_LENGTH}
          autoFocus
          defaultValue={dish?.name}
        />
      </div>

      <div className="field-row">
        <div className="field">
          <label htmlFor="genre">ジャンル</label>
          <select id="genre" name="genre" defaultValue={dish?.genre ?? "japanese"}>
            {GENRES.map((g) => (
              <option key={g.value} value={g.value}>
                {g.label}
              </option>
            ))}
          </select>
        </div>
        <div className="field">
          <label htmlFor="cooking_minutes">調理時間（分）</label>
          <input
            id="cooking_minutes"
            name="cooking_minutes"
            type="number"
            min={1}
            max={600}
            defaultValue={dish?.cooking_minutes ?? ""}
          />
        </div>
      </div>

      <div className="field">
        <label htmlFor="description">メモ</label>
        <textarea id="description" name="description" rows={2} maxLength={500} defaultValue={dish?.description ?? ""} />
      </div>

      <div className="field">
        <label htmlFor="ingredients">材料</label>
        <textarea
          id="ingredients"
          name="ingredients"
          rows={5}
          defaultValue={dish?.ingredients.join("\n")}
          placeholder={"1行に1つ\n例: 豚ロース薄切り 300g"}
        />
      </div>

      <div className="field">
        <label htmlFor="steps">作り方</label>
        <textarea
          id="steps"
          name="steps"
          rows={5}
          defaultValue={dish?.steps.join("\n")}
          placeholder="1行に1手順"
        />
      </div>

      <div className="form-actions">
        <button type="submit" className="button button-primary" disabled={pending}>
          {dish ? "更新する" : "追加する"}
        </button>
        <Link href="/favorites" className="button">
          キャンセル
        </Link>
      </div>
    </form>
  );
}
