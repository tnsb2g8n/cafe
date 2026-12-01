require "test_helper"

class AssistantsControllerTest < ActionDispatch::IntegrationTest
  include AnthropicStub

  test "入力画面を表示する" do
    get assistant_url

    assert_response :success
    assert_select "textarea[name=prompt]"
  end

  test "エージェントの回答と行った変更を表示する" do
    stub_claude(
      claude_tool_use("create_task", { title: "牛乳を買う" }),
      claude_text("登録しました。\n他にもあれば言ってください。")
    )

    assert_difference "Task.count", 1 do
      post assistant_url, params: { prompt: "牛乳を買うタスクを作って" }, as: :turbo_stream
    end

    assert_response :success
    assert_select "turbo-stream[action=update][target=assistant_result]"
    assert_includes response.body, "登録しました。"
    assert_includes response.body, "牛乳を買う"
    assert_includes response.body, "行った変更（1件）"
  end

  test "Turboが無い場合はページ全体を返す" do
    stub_claude(claude_text("タスクは3件あります。"))

    post assistant_url, params: { prompt: "タスクは何件?" }

    assert_response :success
    assert_select ".assistant-text", /タスクは3件あります。/
    assert_select "textarea[name=prompt]", "タスクは何件?"
  end

  test "指示が空ならAPIを呼ばない" do
    post assistant_url, params: { prompt: " " }, as: :turbo_stream

    assert_includes response.body, "指示を入力してください。"
    assert_not_requested :post, AnthropicStub::MESSAGES_URL
  end

  test "APIキーが未設定ならAPIを呼ばずに案内する" do
    original = ENV.delete("ANTHROPIC_API_KEY")

    post assistant_url, params: { prompt: "タスクを作って" }, as: :turbo_stream

    assert_includes response.body, "ANTHROPIC_API_KEY が設定されていません"
    assert_not_requested :post, AnthropicStub::MESSAGES_URL
  ensure
    ENV["ANTHROPIC_API_KEY"] = original
  end

  test "APIエラーはメッセージとして表示する" do
    stub_request(:post, AnthropicStub::MESSAGES_URL).to_return(
      status: 429, headers: { "Content-Type" => "application/json", "retry-after" => "0" },
      body: { type: "error", error: { type: "rate_limit_error", message: "rate limited" } }.to_json
    )

    post assistant_url, params: { prompt: "タスクを作って" }, as: :turbo_stream

    assert_response :success
    assert_includes response.body, "利用上限に達しました"
  end
end
