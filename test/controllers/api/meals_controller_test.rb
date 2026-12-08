require "test_helper"

class Api::MealsControllerTest < ActionDispatch::IntegrationTest
  test "新しい順の一覧と今日の日付を返す" do
    get api_meals_url

    assert_response :success
    assert_equal %w[カレーライス 麻婆豆腐 すき焼き], response.parsed_body["meals"].pluck("name")
    assert_equal Date.current.iso8601, response.parsed_body["today"]
  end

  test "日付を省略すると今夜の晩ごはんとして決める" do
    post api_meals_url, params: { meal: { name: "親子丼" } }, as: :json

    assert_response :created
    assert_equal "親子丼", Meal.find_by!(eaten_on: Date.current).name
  end

  test "お気に入りから決めると料理名はお気に入りのものになる" do
    post api_meals_url, params: { meal: { dish_id: dishes(:ginger_pork).id } }, as: :json

    assert_response :created
    assert_equal({ "name" => "豚の生姜焼き", "dish_id" => dishes(:ginger_pork).id },
                 response.parsed_body.slice("name", "dish_id"))
  end

  test "決め直すと置き換える" do
    post api_meals_url, params: { meal: { name: "親子丼" } }, as: :json
    assert_no_difference "Meal.count" do
      post api_meals_url, params: { meal: { name: "うどん" } }, as: :json
    end

    assert_equal "うどん", Meal.find_by!(eaten_on: Date.current).name
  end

  test "料理名がなければ422" do
    post api_meals_url, params: { meal: { name: "" } }, as: :json

    assert_response :unprocessable_entity
  end

  test "取り消し" do
    assert_difference "Meal.count", -1 do
      delete api_meal_url(meals(:yesterday))
    end
    assert_response :no_content
  end
end
