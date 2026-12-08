"use client";

import { useState, useTransition } from "react";
import { saveFavorite } from "@/app/actions";
import { genreLabel, type Suggestion } from "@/lib/dinner";
import { DecideButton } from "./dinner-actions";

// AIが提案した晩ごはんの候補1つ
export function SuggestionCard({ suggestion }: { suggestion: Suggestion }) {
  const [dishId, setDishId] = useState(suggestion.dish_id);
  const [error, setError] = useState<string | null>(null);
  const [pending, startTransition] = useTransition();

  const save = () => {
    startTransition(async () => {
      const result = await saveFavorite(suggestion);
      if (result.ok) {
        setDishId(result.dishId);
        setError(null);
      } else {
        setError(result.error);
      }
    });
  };

  return (
    <article className="card suggestion">
      <header className="card-title">
        <h3>{suggestion.name}</h3>
        <span className="badge">{genreLabel(suggestion.genre)}</span>
        {suggestion.cooking_minutes && <span className="badge">約{suggestion.cooking_minutes}分</span>}
        {suggestion.dish_id && <span className="badge badge-favorite">お気に入り</span>}
      </header>

      <p className="card-text">{suggestion.description}</p>
      <p className="card-reason">{suggestion.reason}</p>

      {suggestion.tips.length > 0 && (
        <div className="card-tips">
          <span className="badge badge-warn">ラクするコツ</span>
          <ul>
            {suggestion.tips.map((tip, i) => (
              <li key={i}>{tip}</li>
            ))}
          </ul>
        </div>
      )}

      <RecipeDetails ingredients={suggestion.ingredients} steps={suggestion.steps} />

      <div className="card-actions">
        <DecideButton name={suggestion.name} dishId={dishId} />
        {dishId ? (
          <span className="hint">★ お気に入りに保存済み</span>
        ) : (
          <button type="button" className="button" onClick={save} disabled={pending}>
            {pending ? "保存中…" : "☆ お気に入りに保存"}
          </button>
        )}
        {error && (
          <span className="inline-error" role="alert">
            {error}
          </span>
        )}
      </div>
    </article>
  );
}

export function RecipeDetails({ ingredients, steps }: { ingredients: string[]; steps: string[] }) {
  if (ingredients.length === 0 && steps.length === 0) return null;

  return (
    <details className="recipe">
      <summary>材料と作り方</summary>
      {ingredients.length > 0 && (
        <>
          <h4>材料</h4>
          <ul>
            {ingredients.map((item, i) => (
              <li key={i}>{item}</li>
            ))}
          </ul>
        </>
      )}
      {steps.length > 0 && (
        <>
          <h4>作り方</h4>
          <ol>
            {steps.map((step, i) => (
              <li key={i}>{step}</li>
            ))}
          </ol>
        </>
      )}
    </details>
  );
}
