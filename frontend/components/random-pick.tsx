"use client";

import { useState } from "react";
import type { Dish } from "@/lib/dinner";
import { DecideButton } from "./dinner-actions";

type PickedDish = Pick<Dish, "id" | "name">;

// お気に入りからおまかせで1つ選ぶ。続けて押すと直前とは別のものを選ぶ
export function RandomPick({ dishes }: { dishes: PickedDish[] }) {
  const [picked, setPicked] = useState<PickedDish | null>(null);

  if (dishes.length === 0) return null;

  const pick = () => {
    const candidates = dishes.length > 1 ? dishes.filter((d) => d.id !== picked?.id) : dishes;
    setPicked(candidates[Math.floor(Math.random() * candidates.length)]);
  };

  return (
    <div className="random-pick">
      <button type="button" className="button" onClick={pick}>
        {picked ? "🎲 もう一回" : "🎲 おまかせで選ぶ"}
      </button>
      {picked && (
        <p className="random-result" aria-live="polite">
          今夜は <strong>{picked.name}</strong> はどう？ <DecideButton name={picked.name} dishId={picked.id} />
        </p>
      )}
    </div>
  );
}
