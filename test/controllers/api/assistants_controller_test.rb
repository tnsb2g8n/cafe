require "test_helper"

class Api::AssistantsControllerTest < ActionDispatch::IntegrationTest
  include AnthropicStub

  test "エージェントの回答と行った変更を返す" do
    stub_claude(
      claude_tool_use("create_task", { title: "牛乳を買う" }),
      claude_text("登録しました。")
    )

    assert_difference "Task.count", 1 do
      post api_assistant_url, params: { prompt: "牛乳を買うタスクを作って" }, as: :json
    end

    assert_response :success
    body = response.parsed_body
    assert_equal "登録しました。", body["text"]
    assert_equal 1, body["actions"].size
    assert_equal "created", body["actions"][0]["kind"]
    assert_equal "牛乳を買う", body["actions"][0]["task"]["title"]
  end

  test "更新した項目名を日本語で返す" do
    task = tasks(:write_report)
    stub_claude(
      claude_tool_use("update_task", { id: task.id, status: "done" }),
      claude_text("完了にしました。")
    )

    post api_assistant_url, params: { prompt: "レポートを完了にして" }, as: :json

    assert_equal [ "ステータス" ], response.parsed_body["actions"][0]["changes"]
  end

  test "指示が空ならAPIを呼ばない" do
    post api_assistant_url, params: { prompt: " " }, as: :json

    assert_response :unprocessable_entity
    assert_equal "指示を入力してください。", response.parsed_body["error"]
    assert_not_requested :post, AnthropicStub::MESSAGES_URL
  end

  test "APIキーが未設定ならAPIを呼ばずに案内する" do
    original = ENV.delete("ANTHROPIC_API_KEY")

    post api_assistant_url, params: { prompt: "タスクを作って" }, as: :json

    assert_response :service_unavailable
    assert_includes response.parsed_body["error"], "ANTHROPIC_API_KEY が設定されていません"
    assert_not_requested :post, AnthropicStub::MESSAGES_URL
  ensure
    ENV["ANTHROPIC_API_KEY"] = original
  end

  test "APIエラーはメッセージとして返す" do
    stub_request(:post, AnthropicStub::MESSAGES_URL).to_return(
      status: 429, headers: { "Content-Type" => "application/json", "retry-after" => "0" },
      body: { type: "error", error: { type: "rate_limit_error", message: "rate limited" } }.to_json
    )

    post api_assistant_url, params: { prompt: "タスクを作って" }, as: :json

    assert_response :bad_gateway
    assert_includes response.parsed_body["error"], "利用上限に達しました"
  end

  test "会話の履歴を受け取り、次に送り返す内容に行った変更を含める" do
    stub_claude(
      claude_tool_use("create_task", { title: "牛乳を買う" }),
      claude_text("登録しました。")
    )
    history = [ { role: "user", content: "買い物を思い出させて" }, { role: "assistant", content: "何を買いますか？" } ]

    post api_assistant_url, params: { prompt: "牛乳", history: history }, as: :json

    assert_response :success
    task = Task.order(:id).last
    assert_equal "登録しました。\n\n[行った変更]\n- 作成: id=#{task.id} 牛乳を買う", response.parsed_body["history_content"]
    assert_equal %w[user assistant user], claude_request_body(1)["messages"].pluck("role")
  end

  test "不正な会話の履歴は422" do
    post api_assistant_url, params: { prompt: "牛乳", history: [ { role: "assistant", content: "x" } ] }, as: :json

    assert_response :unprocessable_entity
    assert_includes response.parsed_body["error"], "新しい会話"
    assert_not_requested :post, AnthropicStub::MESSAGES_URL
  end
end
