require "test_helper"

class Api::SuggestionsControllerTest < ActionDispatch::IntegrationTest
  include AnthropicStub

  test "候補を返し、何も保存しない" do
    suggestion = {
      name: "親子丼", genre: "japanese", cooking_minutes: 20, description: "説明", reason: "理由",
      ingredients: [ "鶏もも肉" ], steps: [ "煮る" ], tips: [ "めんつゆを使う" ]
    }
    stub_claude(claude_text({ suggestions: [ suggestion ] }.to_json))

    assert_no_difference [ "Dish.count", "Meal.count" ] do
      post api_suggestions_url, params: { conditions: { mood: "warm", style: "bowl" } }, as: :json
    end

    assert_response :success
    assert_equal "親子丼", response.parsed_body.dig("suggestions", 0, "name")
    assert_equal [ "めんつゆを使う" ], response.parsed_body.dig("suggestions", 0, "tips")
  end

  test "全部おまかせでも提案できる" do
    stub_claude(claude_text({ suggestions: [] }.to_json))

    post api_suggestions_url, params: {}, as: :json

    assert_response :success
    assert_equal [], response.parsed_body["suggestions"]
  end

  test "不正な条件は422でAIを呼ばない" do
    post api_suggestions_url, params: { conditions: { mood: "angry", request: "あ" * 201 } }, as: :json

    assert_response :unprocessable_entity
    assert_equal 2, response.parsed_body["errors"].size
    assert_not_requested :post, AnthropicStub::MESSAGES_URL
  end

  test "AIの失敗はエラーメッセージを返す" do
    stub_claude(claude_message([], stop_reason: "refusal"))

    post api_suggestions_url, params: { conditions: { request: "何か" } }, as: :json

    assert_response :bad_gateway
    assert_includes response.parsed_body["error"], "応答できませんでした"
  end
end
