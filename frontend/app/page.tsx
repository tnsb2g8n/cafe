import Link from "next/link";
import { Suspense } from "react";
import { DeleteMealButton } from "@/components/dinner-actions";
import { SuggestForm } from "@/components/suggest-form";
import { fetchMeals } from "@/lib/api";
import { formatDate } from "@/lib/dinner";

export default function TonightPage() {
  return (
    <>
      <div className="page-header">
        <h1>今夜の晩ごはん</h1>
      </div>

      <Suspense fallback={<p className="empty">読み込み中…</p>}>
        <Tonight />
      </Suspense>

      <SuggestForm />
    </>
  );
}

const RECENT_COUNT = 3;

// 今夜の晩ごはんが決まっていれば表示し、最近食べたものも添える
async function Tonight() {
  const { meals, today } = await fetchMeals();
  const tonight = meals.find((meal) => meal.eaten_on === today);
  const recent = meals.filter((meal) => meal.eaten_on < today).slice(0, RECENT_COUNT);

  return (
    <section className={`tonight ${tonight ? "tonight-decided" : ""}`} aria-label="今夜の晩ごはん">
      {tonight ? (
        <div className="tonight-main">
          <p className="tonight-label">{formatDate(today)}の晩ごはん</p>
          <p className="tonight-name">{tonight.name}</p>
          <div className="card-actions">
            <DeleteMealButton id={tonight.id} label="取り消す" confirm={`「${tonight.name}」を取り消しますか？`} />
            <span className="hint">下の提案やお気に入りから選び直すと置き換わります。</span>
          </div>
        </div>
      ) : (
        <div className="tonight-main">
          <p className="tonight-label">{formatDate(today)}</p>
          <p className="tonight-undecided">まだ決まっていません</p>
          <p className="hint">
            質問に答えてAIに提案してもらうか、<Link href="/favorites">お気に入り</Link>から選びましょう。
          </p>
        </div>
      )}

      {recent.length > 0 && (
        <p className="recent">
          最近:{" "}
          {recent.map((meal, i) => (
            <span key={meal.id}>
              {i > 0 && "、"}
              {formatDate(meal.eaten_on)} {meal.name}
            </span>
          ))}
        </p>
      )}
    </section>
  );
}
