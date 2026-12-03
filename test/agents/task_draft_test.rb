require "test_helper"

class TaskDraftTest < ActiveSupport::TestCase
  include AnthropicStub

  test "AIが作った入力内容を返す" do
    stub_claude(claude_text({ title: "田中さんに見積もりを送る", priority: "high", due_on: "2026-12-04" }.to_json))

    draft = TaskDraft.new.call("明日までに田中さんに見積もり送る、急ぎ")

    assert_equal({ title: "田中さんに見積もりを送る", description: nil, priority: "high", due_on: "2026-12-04" }, draft)
  end

  test "長すぎるタイトルは切り詰め、不正な日付は空にする" do
    stub_claude(claude_text({ title: "あ" * 150, due_on: "来週" }.to_json))

    draft = TaskDraft.new.call("メモ")

    assert_equal Task::TITLE_MAX_LENGTH, draft[:title].length
    assert_nil draft[:due_on]
  end

  test "構造化出力で今日の日付を伝えてリクエストする" do
    stub_claude(claude_text({ title: "x" }.to_json))

    TaskDraft.new.call("メモ")

    body = claude_request_body(1)
    assert_equal "json_schema", body.dig("output_config", "format", "type")
    assert_equal %w[title], body.dig("output_config", "format", "schema", "required")
    assert_includes body["system"], Date.current.iso8601
  end
end
