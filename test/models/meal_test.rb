require "test_helper"

class MealTest < ActiveSupport::TestCase
  test "decide はその日の晩ごはんを作る" do
    meal = Meal.decide(eaten_on: Date.current, name: "オムライス")

    assert meal.persisted?
    assert_equal "オムライス", meal.name
  end

  test "decide はすでに決まっている日を置き換える" do
    assert_no_difference "Meal.count" do
      Meal.decide(eaten_on: Date.current - 1, name: "生姜焼き", dish: dishes(:ginger_pork))
    end

    meal = meals(:yesterday).reload
    assert_equal "生姜焼き", meal.name
    assert_equal dishes(:ginger_pork), meal.dish
  end

  test "料理名がなければ保存しない" do
    meal = Meal.decide(eaten_on: Date.current, name: " ")

    assert_not meal.persisted?
    assert_includes meal.errors.full_messages, "料理名を入力してください"
  end
end
