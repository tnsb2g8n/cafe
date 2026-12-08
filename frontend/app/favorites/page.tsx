import type { Metadata } from "next";
import Link from "next/link";
import { Suspense } from "react";
import { DecideButton, DeleteDishButton } from "@/components/dinner-actions";
import { RandomPick } from "@/components/random-pick";
import { RecipeDetails } from "@/components/suggestion-card";
import { fetchDishes } from "@/lib/api";
import { type Dish, genreLabel } from "@/lib/dinner";

export const metadata: Metadata = { title: "お気に入り" };

export default function FavoritesPage() {
  return (
    <>
      <div className="page-header">
        <h1>お気に入り</h1>
        <Link href="/favorites/new" className="button button-primary">
          ＋ 追加
        </Link>
      </div>

      <Suspense fallback={<p className="empty">読み込み中…</p>}>
        <Favorites />
      </Suspense>
    </>
  );
}

async function Favorites() {
  const dishes = await fetchDishes();

  if (dishes.length === 0) {
    return (
      <p className="empty">
        お気に入りはまだありません。AIの提案から保存するか、「＋ 追加」から登録できます。
      </p>
    );
  }

  return (
    <>
      <RandomPick dishes={dishes.map(({ id, name }) => ({ id, name }))} />
      <ul className="card-list">
        {dishes.map((dish) => (
          <DishItem key={dish.id} dish={dish} />
        ))}
      </ul>
    </>
  );
}

function DishItem({ dish }: { dish: Dish }) {
  return (
    <li className="card" id={`dish_${dish.id}`}>
      <div className="card-title">
        <h3>{dish.name}</h3>
        <span className="badge">{genreLabel(dish.genre)}</span>
        {dish.cooking_minutes && <span className="badge">約{dish.cooking_minutes}分</span>}
      </div>
      {dish.description && <p className="card-text">{dish.description}</p>}
      <RecipeDetails ingredients={dish.ingredients} steps={dish.steps} />
      <div className="card-actions">
        <DecideButton name={dish.name} dishId={dish.id} />
        <Link href={`/favorites/${dish.id}/edit`} className="button">
          編集
        </Link>
        <DeleteDishButton id={dish.id} name={dish.name} />
      </div>
    </li>
  );
}
