require "test_helper"

class TaskSearchTest < ActiveSupport::TestCase
  include AnthropicStub

  def stub_filters(filters)
    stub_claude(claude_text(filters.to_json))
  end

  test "AIが返した条件でタスクを絞り込む" do
    stub_filters(summary: "未完了で優先度が高いタスク", statuses: %w[todo doing], priorities: %w[high])

    result = TaskSearch.new.call("優先度高めでまだ終わってないやつ")

    assert_equal "未完了で優先度が高いタスク", result.summary
    assert_equal [ tasks(:write_report) ], result.scope.to_a
  end

  test "キーワードはどれか1つに一致すればよい" do
    stub_filters(summary: "レビューやコーヒー関連", keywords: %w[レビュー コーヒー])

    result = TaskSearch.new.call("レビューかコーヒーの話")

    assert_equal [ tasks(:buy_coffee), tasks(:review_code) ].sort_by(&:id), result.scope.order(:id).to_a
  end

  test "期限の範囲と期限切れで絞り込む" do
    stub_filters(summary: "期限切れ", overdue: true)
    assert_equal [ tasks(:review_code) ], TaskSearch.new.call("期限切れ").scope.to_a

    stub_filters(summary: "今日から1週間", due_from: Date.current.iso8601, due_to: (Date.current + 7).iso8601)
    assert_equal [ tasks(:write_report) ], TaskSearch.new.call("1週間以内").scope.to_a
  end

  test "不正な日付は無視する" do
    stub_filters(summary: "不明", due_to: "来週")

    assert_equal 3, TaskSearch.new.call("来週").scope.count
  end

  test "構造化出力・モデル・フォールバックを指定し、今日の日付を伝える" do
    stub_filters(summary: "すべて")

    TaskSearch.new.call("全部")

    assert_requested(:post, AnthropicStub::MESSAGES_URL, times: 1) do |request|
      body = JSON.parse(request.body)
      assert_equal "claude-opus-5-5", body["model"]
      assert_equal "default", body["fallbacks"]
      assert_equal "json_schema", body.dig("output_config", "format", "type")
      assert_includes body.dig("output_config", "format", "schema", "properties").keys, "keywords"
      assert_includes body["system"], Date.current.iso8601
    end
  end

  test "拒否された場合はエラーにする" do
    stub_claude(claude_message([], stop_reason: "refusal"))

    error = assert_raises(ClaudeApi::Error) { TaskSearch.new.call("何か") }
    assert_includes error.message, "応答できませんでした"
  end

  test "APIの認証エラーを利用者向けのメッセージに変換する" do
    stub_request(:post, AnthropicStub::MESSAGES_URL).to_return(
      status: 401, headers: { "Content-Type" => "application/json" },
      body: { type: "error", error: { type: "authentication_error", message: "invalid x-api-key" } }.to_json
    )

    error = assert_raises(ClaudeApi::Error) { TaskSearch.new.call("何か") }
    assert_includes error.message, "APIキー"
  end
end
