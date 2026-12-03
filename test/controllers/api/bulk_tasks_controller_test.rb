require "test_helper"

class Api::BulkTasksControllerTest < ActionDispatch::IntegrationTest
  test "まとめて作成して件数を返す" do
    assert_difference "Task.count", 2 do
      post api_bulk_tasks_url, params: { bulk_task: { titles: "A\nB", priority: "low", due_on: "" } }, as: :json
    end

    assert_response :created
    assert_equal 2, response.parsed_body["created_count"]
  end

  test "エラー時は作成せず行番号つきのメッセージを返す" do
    assert_no_difference "Task.count" do
      post api_bulk_tasks_url, params: { bulk_task: { titles: "OK\n#{"a" * 101}", priority: "low" } }, as: :json
    end

    assert_response :unprocessable_entity
    assert_includes response.parsed_body["errors"], "2行目: タイトルは100文字以内で入力してください"
  end
end
