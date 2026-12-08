import type { Metadata } from "next";
import Link from "next/link";
import { Suspense } from "react";
import { DeleteMealButton } from "@/components/dinner-actions";
import { fetchMeals } from "@/lib/api";
import { formatDate } from "@/lib/dinner";

export const metadata: Metadata = { title: "履歴" };

export default function HistoryPage() {
  return (
    <>
      <div className="page-header">
        <h1>晩ごはんの履歴</h1>
      </div>
      <Suspense fallback={<p className="empty">読み込み中…</p>}>
        <History />
      </Suspense>
    </>
  );
}

async function History() {
  const { meals, today } = await fetchMeals();

  if (meals.length === 0) {
    return (
      <p className="empty">
        まだ記録がありません。<Link href="/">今夜の晩ごはん</Link>を決めると、ここに残ります。
      </p>
    );
  }

  return (
    <ul className="history-list">
      {meals.map((meal) => (
        <li key={meal.id} className="history-item">
          <span className="history-date">{formatDate(meal.eaten_on)}</span>
          <span className="history-name">
            {meal.name}
            {meal.eaten_on === today && <span className="badge badge-favorite">今夜</span>}
            {meal.dish_id && (
              <Link href={`/favorites/${meal.dish_id}/edit`} className="badge">
                お気に入り
              </Link>
            )}
          </span>
          <DeleteMealButton id={meal.id} confirm={`${formatDate(meal.eaten_on)}の「${meal.name}」を削除しますか？`} />
        </li>
      ))}
    </ul>
  );
}
