# 初回セットアップ時のサンプルデータ（開発・テスト用）。
# 本番は家族の実際の記録だけにしたいので入れない（本番の起動時の db:prepare でも実行されるため）
return if Rails.env.production?

if Dish.none?
  Dish.create!([
    { name: "豚の生姜焼き", genre: :japanese, cooking_minutes: 20,
      ingredients: "豚ロース薄切り 300g\n玉ねぎ 1/2個\nキャベツ 適量\nしょうが 1かけ",
      steps: "しょうがをすりおろし、醤油・みりん・酒と合わせてタレを作る\n玉ねぎを薄切りにする\n豚肉と玉ねぎを焼き、タレを絡める\n千切りキャベツと盛り付ける" },
    { name: "鶏むね肉のトマト煮", genre: :western, cooking_minutes: 30,
      ingredients: "鶏むね肉 1枚\nトマト缶 1缶\n玉ねぎ 1個\nにんにく 1かけ" },
    { name: "麻婆豆腐", genre: :chinese, cooking_minutes: 20,
      ingredients: "豆腐 1丁\n豚ひき肉 150g\n長ねぎ 1/2本\n豆板醤 小さじ1" }
  ])
end

if Meal.none?
  Meal.create!([
    { name: "カレーライス", eaten_on: Date.current - 1 },
    { name: "麻婆豆腐", eaten_on: Date.current - 2, dish: Dish.find_by(name: "麻婆豆腐") },
    { name: "焼き鮭と味噌汁", eaten_on: Date.current - 3 }
  ])
end
