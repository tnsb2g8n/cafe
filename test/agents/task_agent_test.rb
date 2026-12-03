require "test_helper"

class TaskAgentTest < ActiveSupport::TestCase
  include AnthropicStub

  test "ツールでタスクを作成し、最終回答と変更内容を返す" do
    stub_claude(
      claude_tool_use("create_task", { title: "牛乳を買う", priority: "high", due_on: "2026-12-01" }),
      claude_text("牛乳を買うタスクを登録しました。")
    )

    result = nil
    assert_difference "Task.count", 1 do
      result = TaskAgent.new.run("牛乳を買うタスクを作って")
    end

    task = Task.order(:id).last
    assert_equal "牛乳を買う", task.title
    assert task.priority_high?
    assert_equal Date.new(2026, 12, 1), task.due_on
    assert_equal "牛乳を買うタスクを登録しました。", result.text
    assert_equal [ [ :created, task ] ], result.actions.map { |action| [ action.kind, action.task ] }
  end

  test "モデル・フォールバック・ツール定義を付けてリクエストする" do
    stub_claude(claude_text("了解しました。"))

    TaskAgent.new.run("こんにちは")

    assert_requested(:post, AnthropicStub::MESSAGES_URL, times: 1) do |request|
      body = JSON.parse(request.body)
      assert_equal "claude-opus-5-5", body["model"]
      assert_equal "default", body["fallbacks"]
      assert_equal %w[list_tasks create_task update_task], body["tools"].map { |tool| tool["name"] }
      assert_includes body["system"], Date.current.iso8601
      assert_includes request.headers["Anthropic-Beta"], "server-side-fallback-2026-07-01"
    end
  end

  test "これまでの会話を messages の前に付けて送る" do
    stub_claude(claude_text("週次レポートにしました。"))
    history = [
      { role: "user", content: "レポートのタスクを急ぎにして" },
      { role: "assistant", content: "どのレポートですか？" }
    ]

    TaskAgent.new.run("週次のほう", history: history)

    messages = claude_request_body(1)["messages"]
    assert_equal %w[user assistant user], messages.pluck("role")
    assert_equal [ "レポートのタスクを急ぎにして", "どのレポートですか？", "週次のほう" ], messages.pluck("content")
  end

  test "会話の履歴の形を検証する" do
    assert TaskAgent.valid_history?([])
    assert TaskAgent.valid_history?([ { role: "user", content: "a" }, { role: "assistant", content: "b" } ])
    assert_not TaskAgent.valid_history?(nil)
    assert_not TaskAgent.valid_history?([ { role: "user", content: "a" } ])
    assert_not TaskAgent.valid_history?([ { role: "assistant", content: "a" }, { role: "user", content: "b" } ])
    assert_not TaskAgent.valid_history?([ { role: "user", content: "a" }, { role: "assistant", content: " " } ])
    assert_not TaskAgent.valid_history?([ { role: "user", content: "a" }, { role: "assistant", content: "b" * 10_001 } ])
    too_long = Array.new(TaskAgent::MAX_HISTORY_MESSAGES + 2) { |i| { role: i.even? ? "user" : "assistant", content: "x" } }
    assert_not TaskAgent.valid_history?(too_long)
  end

  test "一覧を調べてから既存タスクを更新する" do
    task = tasks(:review_code)
    stub_claude(
      claude_tool_use("list_tasks", { query: "レビュー" }),
      claude_tool_use("update_task", { id: task.id, status: "done" }),
      claude_text("コードレビューを完了にしました。")
    )

    result = TaskAgent.new.run("レビューのタスクを完了にして")

    assert task.reload.done?
    assert_equal [ [ :updated, [ "status" ] ] ], result.actions.map { |action| [ action.kind, action.changes ] }

    listed = JSON.parse(tool_result(claude_request_body(2))["content"])
    assert_equal 1, listed["total"]
    assert_equal task.id, listed["tasks"].first["id"]
  end

  test "ツールの失敗はエラーとしてモデルに返し、処理は続ける" do
    stub_claude(
      claude_tool_use("create_task", { title: "a" * 101 }),
      claude_text("タイトルが長すぎるため登録できませんでした。")
    )

    result = nil
    assert_no_difference "Task.count" do
      result = TaskAgent.new.run("長いタイトルで作って")
    end

    assert_empty result.actions
    error = tool_result(claude_request_body(2))
    assert error["is_error"]
    assert_includes error["content"], "タイトルは100文字以内で入力してください"
  end

  test "存在しないidや不正な日付もツールエラーになる" do
    assert_raises(ActiveRecord::RecordNotFound) do
      TaskAgent::UpdateTask.new([]).call(TaskAgent::UpdateTask::Input.new(id: 0, status: :done))
    end
    assert_raises(Date::Error) do
      TaskAgent::CreateTask.new([]).call(TaskAgent::CreateTask::Input.new(title: "x", due_on: "明日"))
    end
  end

  test "ステップ数の上限で打ち切ったことを伝える" do
    stub_claude(*Array.new(TaskAgent::MAX_ITERATIONS) { claude_tool_use("list_tasks", {}) })

    result = TaskAgent.new.run("ずっと調べて")

    assert_includes result.text, "途中で打ち切りました"
    assert_requested(:post, AnthropicStub::MESSAGES_URL, times: TaskAgent::MAX_ITERATIONS)
  end

  test "拒否された場合はエラーにする" do
    stub_claude(claude_message([], stop_reason: "refusal"))

    error = assert_raises(TaskAgent::Error) { TaskAgent.new.run("何か") }
    assert_includes error.message, "応答できませんでした"
  end

  test "APIの認証エラーを利用者向けのメッセージに変換する" do
    stub_request(:post, AnthropicStub::MESSAGES_URL).to_return(
      status: 401, headers: { "Content-Type" => "application/json" },
      body: { type: "error", error: { type: "authentication_error", message: "invalid x-api-key" } }.to_json
    )

    error = assert_raises(TaskAgent::Error) { TaskAgent.new.run("何か") }
    assert_includes error.message, "APIキー"
  end

  private

  def tool_result(body)
    body["messages"].last["content"].find { |block| block["type"] == "tool_result" }
  end
end
