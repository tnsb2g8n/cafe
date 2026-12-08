# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_08_000000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "dishes", force: :cascade do |t|
    t.string "name", null: false
    t.text "description"
    t.string "genre", default: "other", null: false
    t.integer "cooking_minutes"
    t.text "ingredients"
    t.text "steps"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_dishes_on_name", unique: true
  end

  create_table "meals", force: :cascade do |t|
    t.string "name", null: false
    t.date "eaten_on", null: false
    t.bigint "dish_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dish_id"], name: "index_meals_on_dish_id"
    t.index ["eaten_on"], name: "index_meals_on_eaten_on", unique: true
  end

  add_foreign_key "meals", "dishes", on_delete: :nullify
end
