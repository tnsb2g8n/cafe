require "test_helper"

class Api::TasksControllerTest < ActionDispatch::IntegrationTest
  include AnthropicStub
  test "一覧とステータスごとの件数を返す" do
    get api_tasks_url, as: :json

    assert_response :success
    body = response.parsed_body
    assert_equal 3, body["tasks"].size
    assert_equal({ "todo" => 1, "doing" => 1, "done" => 1 }, body["counts"])
  end

  test "ステータスと検索語で絞り込む" do
    get api_tasks_url, params: { status: "doing" }
    assert_equal [ "コードレビュー" ], response.parsed_body["tasks"].pluck("title")

    get api_tasks_url, params: { q: "コーヒー" }
    assert_equal 1, response.parsed_body["tasks"].size

    get api_tasks_url, params: { q: "存在しない" }
    assert_empty response.parsed_body["tasks"]
    assert_equal({ "todo" => 0, "doing" => 0, "done" => 0 }, response.parsed_body["counts"])
  end

  test "件数は検索語で絞り込み、ステータスでは絞り込まない" do
    get api_tasks_url, params: { status: "doing", q: "レ" }

    assert_equal({ "todo" => 1, "doing" => 1, "done" => 0 }, response.parsed_body["counts"])
  end

  test "1件を返す" do
    task = tasks(:review_code)

    get api_task_url(task)

    assert_response :success
    body = response.parsed_body
    assert_equal "コードレビュー", body["title"]
    assert_equal "doing", body["status"]
    assert_equal "medium", body["priority"]
    assert_equal true, body["overdue"]
  end

  test "存在しないタスクは404を返す" do
    get api_task_url(id: 0)

    assert_response :not_found
  end

  test "タスクを作成する" do
    assert_difference "Task.count", 1 do
      post api_tasks_url, params: { task: { title: "買い物", priority: "high", due_on: "2026-12-01" } }, as: :json
    end

    assert_response :created
    task = Task.order(:id).last
    assert_equal "買い物", task.title
    assert task.priority_high?
    assert_equal Date.new(2026, 12, 1), task.due_on
    assert_equal task.id, response.parsed_body["id"]
  end

  test "タイトルが空なら作成せずエラーを返す" do
    assert_no_difference "Task.count" do
      post api_tasks_url, params: { task: { title: "" } }, as: :json
    end

    assert_response :unprocessable_entity
    assert_equal [ "タイトルを入力してください" ], response.parsed_body["errors"]
  end

  test "タスクを更新する" do
    task = tasks(:write_report)

    patch api_task_url(task), params: { task: { title: "月次レポートを書く", status: "done" } }, as: :json

    assert_response :success
    assert_equal "月次レポートを書く", task.reload.title
    assert task.done?
  end

  test "不正なステータスでは更新しない" do
    task = tasks(:write_report)

    patch api_task_url(task), params: { task: { status: "unknown" } }, as: :json

    assert_response :unprocessable_entity
    assert task.reload.todo?
  end

  test "タスクを削除する" do
    assert_difference "Task.count", -1 do
      delete api_task_url(tasks(:buy_coffee))
    end

    assert_response :no_content
  end

  test "ai=1 ならAIの条件で絞り込み、解釈と件数を返す" do
    stub_claude(claude_text({ summary: "未完了のタスク", statuses: %w[todo doing] }.to_json))

    get api_tasks_url, params: { q: "まだ終わってないもの", ai: "1", status: "todo" }

    assert_response :success
    body = response.parsed_body
    assert_equal "未完了のタスク", body["ai_summary"]
    assert_equal [ "週次レポートを書く" ], body["tasks"].pluck("title")
    assert_equal({ "todo" => 1, "doing" => 1, "done" => 0 }, body["counts"])
  end

  test "AI検索の失敗はエラーメッセージを返す" do
    stub_claude(claude_message([], stop_reason: "refusal"))

    get api_tasks_url, params: { q: "何か", ai: "1" }

    assert_response :bad_gateway
    assert_includes response.parsed_body["error"], "応答できませんでした"
  end

  test "AI検索はAPIキーが未設定なら案内する" do
    original = ENV.delete("ANTHROPIC_API_KEY")

    get api_tasks_url, params: { q: "何か", ai: "1" }

    assert_response :service_unavailable
    assert_includes response.parsed_body["error"], "ANTHROPIC_API_KEY"
    assert_not_requested :post, AnthropicStub::MESSAGES_URL
  ensure
    ENV["ANTHROPIC_API_KEY"] = original
  end

  test "AI検索の検索文が長すぎれば422" do
    get api_tasks_url, params: { q: "あ" * (TaskSearch::MAX_QUERY_LENGTH + 1), ai: "1" }

    assert_response :unprocessable_entity
    assert_not_requested :post, AnthropicStub::MESSAGES_URL
  end

  test "検索語がなければ ai=1 でもAIを呼ばない" do
    get api_tasks_url, params: { ai: "1" }

    assert_response :success
    assert_equal 3, response.parsed_body["tasks"].size
    assert_not_requested :post, AnthropicStub::MESSAGES_URL
  end
end
