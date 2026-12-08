require "test_helper"

class DishTest < ActiveSupport::TestCase
  test "材料と作り方は1行1項目で返し、空行は無視する" do
    dish = Dish.new(ingredients: "豚肉\n\n  玉ねぎ  \n", steps: nil)

    assert_equal %w[豚肉 玉ねぎ], dish.ingredient_list
    assert_equal [], dish.step_list
  end

  test "同じ料理名は登録できない（前後の空白は無視）" do
    dish = Dish.new(name: " 豚の生姜焼き ")

    assert_not dish.valid?
    assert_includes dish.errors.full_messages, "料理名はすでに登録されています"
  end

  test "調理時間は正の整数で上限まで" do
    assert Dish.new(name: "a", cooking_minutes: nil).valid?
    assert_not Dish.new(name: "a", cooking_minutes: 0).valid?
    assert_not Dish.new(name: "a", cooking_minutes: Dish::MAX_COOKING_MINUTES + 1).valid?
  end

  test "削除しても食べた記録は残る" do
    meal = meals(:two_days_ago)

    dishes(:mapo_tofu).destroy!

    assert_nil meal.reload.dish_id
    assert_equal "麻婆豆腐", meal.name
  end
end
