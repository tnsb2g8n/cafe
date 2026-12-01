# 自然文の指示を受け、タスクの検索・作成・更新ツールを使って作業するAIエージェント。
# ツール呼び出しのループはSDKのtool runnerに任せている。
class TaskAgent
  class Error < StandardError; end

  MODEL = :"claude-opus-5-5"
  MAX_ITERATIONS = 15
  MAX_PROMPT_LENGTH = 2000

  # agentが行った変更1件。kindは :created か :updated
  Action = Data.define(:kind, :task, :changes)
  Result = Data.define(:text, :actions)

  def self.configured?
    ENV["ANTHROPIC_API_KEY"].present?
  end

  def initialize(client: Anthropic::Client.new(timeout: 120))
    @client = client
  end

  def run(prompt)
    actions = []
    runner = @client.beta.messages.tool_runner(
      model: MODEL,
      max_tokens: 16_000,
      max_iterations: MAX_ITERATIONS,
      system_: system_prompt,
      output_config: { effort: :medium },
      # 安全分類器に拒否された場合はサーバー側で代替モデルに再実行させる
      fallbacks: :default,
      betas: [ "server-side-fallback-2026-07-01" ],
      tools: [ ListTasks.new, CreateTask.new(actions), UpdateTask.new(actions) ],
      messages: [ { role: "user", content: prompt } ]
    )

    final = nil
    runner.each_message { |message| final = message }

    Result.new(text: final_text(final), actions: actions)
  rescue Anthropic::Errors::AuthenticationError, Anthropic::Errors::PermissionDeniedError
    raise Error, "APIキーが無効か、権限がありません。ANTHROPIC_API_KEY を確認してください。"
  rescue Anthropic::Errors::RateLimitError
    raise Error, "APIの利用上限に達しました。しばらく待ってからもう一度お試しください。"
  rescue Anthropic::Errors::APIConnectionError
    raise Error, "AIサービスに接続できませんでした。ネットワークを確認してもう一度お試しください。"
  rescue Anthropic::Errors::APIStatusError => e
    Rails.logger.error("TaskAgent API error: #{e.class} #{e.message}")
    raise Error, "AIサービスでエラーが発生しました（#{e.status}）。"
  end

  private

  def system_prompt
    <<~PROMPT
      あなたはタスク管理アプリに組み込まれたアシスタントです。ユーザーの指示に応じて、ツールでタスクを検索・作成・更新します。

      - 今日の日付は #{Date.current.iso8601}（#{%w[日 月 火 水 木 金 土][Date.current.wday]}曜日）です。「明日」「来週金曜」などはこの日付を基準に解釈してください。
      - 既存タスクに関する質問や更新の依頼では、推測せず先に list_tasks で現状を確認してください。
      - タスクの削除はできません。頼まれた場合は、できないことを伝え、一覧画面から削除できると案内してください。
      - 指示があいまいで複数の解釈があり得る場合は、変更を行わずに確認の質問を返してください。
      - 最後に、行ったことや質問への答えを日本語で簡潔に伝えてください。回答はプレーンテキストとしてそのまま画面に表示されるため、Markdown記法は使わないでください。
    PROMPT
  end

  def final_text(message)
    raise Error, "AIから応答がありませんでした。" if message.nil?
    raise Error, "この依頼にはAIが応答できませんでした。内容を変えてお試しください。" if message.stop_reason == :refusal

    text = message.content.filter_map { |block| block.text if block.type == :text }.join("\n").strip
    case message.stop_reason
    when :tool_use
      [ text.presence, "処理のステップ数が上限に達したため、途中で打ち切りました。" ].compact.join("\n\n")
    when :max_tokens
      [ text.presence, "（応答が長すぎたため途中で切れています）" ].compact.join("\n\n")
    else
      text
    end
  end
end
