// 晩ごはんアプリの型と表示用ラベル（サーバー・クライアント共通）

export const GENRES = [
  { value: "japanese", label: "和食" },
  { value: "western", label: "洋食" },
  { value: "chinese", label: "中華" },
  { value: "ethnic", label: "エスニック" },
  { value: "other", label: "その他" },
] as const;

export type Genre = (typeof GENRES)[number]["value"];

// お気に入りのメニュー
export type Dish = {
  id: number;
  name: string;
  description: string | null;
  genre: Genre;
  cooking_minutes: number | null;
  ingredients: string[];
  steps: string[];
  created_at: string;
  updated_at: string;
};

// 晩ごはんに食べたもの（1日1件）
export type Meal = {
  id: number;
  name: string;
  eaten_on: string; // YYYY-MM-DD
  dish_id: number | null;
};

// AIが提案した晩ごはんの候補
export type Suggestion = {
  name: string;
  genre: Genre;
  cooking_minutes: number | null;
  description: string;
  reason: string;
  ingredients: string[];
  steps: string[];
  tips: string[]; // ラクするコツ
  dish_id: number | null; // お気に入りと同じ料理なら、そのid
};

// 提案を頼むときの条件（質問への答え）。選択式の項目は空文字なら「おまかせ」
export type DinnerConditions = {
  mood: string;
  main: string;
  genre: string;
  style: string;
  request: string;
  avoid: string;
};

export const EMPTY_CONDITIONS: DinnerConditions = { mood: "", main: "", genre: "", style: "", request: "", avoid: "" };

type ChoiceKey = "mood" | "main" | "genre" | "style";
export type Question = {
  key: ChoiceKey;
  question: string;
  options: { value: string; label: string; emoji: string }[];
};

// 選択式の質問。value は Rails側の DinnerConditions の選択肢と合わせる
export const QUESTIONS: Question[] = [
  {
    key: "mood",
    question: "今日の気分は？",
    options: [
      { value: "hearty", label: "がっつり食べたい", emoji: "🍖" },
      { value: "light", label: "さっぱりしたい", emoji: "🍋" },
      { value: "warm", label: "あったまりたい", emoji: "🍲" },
      { value: "gentle", label: "やさしい味がいい", emoji: "🍵" },
    ],
  },
  {
    key: "main",
    question: "メインは何がいい？",
    options: [
      { value: "meat", label: "肉", emoji: "🥩" },
      { value: "fish", label: "魚", emoji: "🐟" },
      { value: "egg_tofu", label: "卵・豆腐", emoji: "🥚" },
    ],
  },
  {
    key: "genre",
    question: "ジャンルは？",
    options: [
      { value: "japanese", label: "和食", emoji: "🍙" },
      { value: "western", label: "洋食", emoji: "🍝" },
      { value: "chinese", label: "中華", emoji: "🥟" },
    ],
  },
  {
    key: "style",
    question: "どんな形で食べたい？",
    options: [
      { value: "rice", label: "ごはん＋おかず", emoji: "🍚" },
      { value: "bowl", label: "丼・ワンプレート", emoji: "🍛" },
      { value: "noodles", label: "麺", emoji: "🍜" },
    ],
  },
];

export function answerLabel(question: Question, value: string) {
  return question.options.find((o) => o.value === value)?.label ?? "おまかせ";
}

// Rails側の上限に合わせた値
export const DISH_NAME_MAX_LENGTH = 50;
export const FREE_TEXT_MAX_LENGTH = 200;
export const MAX_COOKING_MINUTES = 20; // 提案する料理の調理時間（DinnerSuggester::MAX_MINUTES）

export function genreLabel(genre: Genre) {
  return GENRES.find((g) => g.value === genre)?.label ?? genre;
}

const WEEKDAYS = ["日", "月", "火", "水", "木", "金", "土"];

// "2026-12-08" → "12/8（火）"
export function formatDate(isoDate: string) {
  const [y, m, d] = isoDate.split("-").map(Number);
  const weekday = WEEKDAYS[new Date(Date.UTC(y, m - 1, d)).getUTCDay()];
  return `${m}/${d}（${weekday}）`;
}
