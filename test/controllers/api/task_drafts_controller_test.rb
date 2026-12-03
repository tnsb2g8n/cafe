require "test_helper"

class Api::TaskDraftsControllerTest < ActionDispatch::IntegrationTest
  include AnthropicStub

  test "下書きを返し、タスクは保存しない" do
    stub_claude(claude_text({ title: "牛乳を買う", priority: "low" }.to_json))

    assert_no_difference "Task.count" do
      post api_task_drafts_url, params: { text: "そのうち牛乳" }, as: :json
    end

    assert_response :success
    assert_equal({ "title" => "牛乳を買う", "description" => nil, "priority" => "low", "due_on" => nil }, response.parsed_body)
  end

  test "空や長すぎるメモは422" do
    post api_task_drafts_url, params: { text: " " }, as: :json
    assert_response :unprocessable_entity

    post api_task_drafts_url, params: { text: "あ" * (TaskDraft::MAX_TEXT_LENGTH + 1) }, as: :json
    assert_response :unprocessable_entity

    assert_not_requested :post, AnthropicStub::MESSAGES_URL
  end

  test "AIの失敗はエラーメッセージを返す" do
    stub_claude(claude_message([], stop_reason: "refusal"))

    post api_task_drafts_url, params: { text: "何か" }, as: :json

    assert_response :bad_gateway
    assert_includes response.parsed_body["error"], "応答できませんでした"
  end
end
