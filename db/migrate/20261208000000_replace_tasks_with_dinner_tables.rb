# タスク管理アプリから晩ごはんアプリへの作り直し。tasks を消し、お気に入りメニューと食べた記録を作る
class ReplaceTasksWithDinnerTables < ActiveRecord::Migration[8.1]
  def change
    drop_table :tasks do |t|
      t.string :title, null: false
      t.text :description
      t.integer :status, null: false, default: 0
      t.integer :priority, null: false, default: 1
      t.date :due_on
      t.timestamps
      t.index :status
      t.index :due_on
    end

    # お気に入りのメニュー
    create_table :dishes do |t|
      t.string :name, null: false
      t.text :description
      t.string :genre, null: false, default: "other"
      t.integer :cooking_minutes
      t.text :ingredients # 1行に1つ
      t.text :steps       # 1行に1手順
      t.timestamps
      t.index :name, unique: true
    end

    # 晩ごはんに食べたもの（1日1件）
    create_table :meals do |t|
      t.string :name, null: false
      t.date :eaten_on, null: false
      t.references :dish, foreign_key: { on_delete: :nullify }
      t.timestamps
      t.index :eaten_on, unique: true
    end
  end
end
