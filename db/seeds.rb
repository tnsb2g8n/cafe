# 初回セットアップ時のサンプルデータ
if Task.none?
  Task.create!([
    { title: "要件を整理する", description: "必要な機能を洗い出して優先順位をつける", status: :done, priority: :high, due_on: Date.current - 2 },
    { title: "画面デザインを作る", description: "一覧画面とフォームのレイアウトを決める", status: :doing, priority: :medium, due_on: Date.current + 3 },
    { title: "テストを書く", status: :todo, priority: :medium, due_on: Date.current + 7 },
    { title: "READMEを更新する", status: :todo, priority: :low }
  ])
end
