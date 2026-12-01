# Messages APIの応答を順番に返すスタブ。SDKのtool runnerは本物を動かす
module AnthropicStub
  MESSAGES_URL = "https://api.anthropic.com/v1/messages?beta=true"

  def stub_claude(*responses)
    stub_request(:post, MESSAGES_URL).to_return(
      *responses.map { |body| { status: 200, body: body.to_json, headers: { "Content-Type" => "application/json" } } }
    )
  end

  def claude_tool_use(name, input, id: "toolu_#{name}")
    claude_message([ { type: "tool_use", id: id, name: name, input: input } ], stop_reason: "tool_use")
  end

  def claude_text(text, stop_reason: "end_turn")
    claude_message([ { type: "text", text: text } ], stop_reason: stop_reason)
  end

  def claude_message(content, stop_reason:)
    {
      id: "msg_test", type: "message", role: "assistant", model: "claude-opus-5-5",
      content: content, stop_reason: stop_reason, stop_sequence: nil,
      usage: { input_tokens: 10, output_tokens: 10 }
    }
  end

  # n回目（1始まり）のリクエストボディ
  def claude_request_body(n)
    bodies = []
    assert_requested(:post, MESSAGES_URL, at_least_times: n) { |request| bodies << JSON.parse(request.body) }
    bodies.uniq[n - 1]
  end
end
