require "test_helper"

class Api::DishesControllerTest < ActionDispatch::IntegrationTest
  test "一覧は料理名順で、材料と作り方を配列で返す" do
    get api_dishes_url

    assert_response :success
    names = response.parsed_body.pluck("name")
    assert_equal names.sort, names
    ginger = response.parsed_body.find { it["name"] == "豚の生姜焼き" }
    assert_equal [ "豚ロース薄切り 300g", "玉ねぎ 1/2個" ], ginger["ingredients"]
  end

  test "AIの提案のように配列で材料を渡して保存できる" do
    assert_difference "Dish.count" do
      post api_dishes_url, params: {
        dish: { name: "親子丼", genre: "japanese", cooking_minutes: 20, ingredients: [ "鶏もも肉", "卵" ], steps: [ "煮る" ] }
      }, as: :json
    end

    assert_response :created
    assert_equal "鶏もも肉\n卵", Dish.find_by!(name: "親子丼").ingredients
  end

  test "フォームから1行1項目の文字列でも保存できる" do
    patch api_dish_url(dishes(:mapo_tofu)), params: { dish: { ingredients: "豆腐\nひき肉" } }, as: :json

    assert_response :success
    assert_equal %w[豆腐 ひき肉], response.parsed_body["ingredients"]
  end

  test "同じ名前は422" do
    post api_dishes_url, params: { dish: { name: "麻婆豆腐" } }, as: :json

    assert_response :unprocessable_entity
    assert_equal [ "料理名はすでに登録されています" ], response.parsed_body["errors"]
  end

  test "削除" do
    assert_difference "Dish.count", -1 do
      delete api_dish_url(dishes(:mapo_tofu))
    end
    assert_response :no_content
  end
end
