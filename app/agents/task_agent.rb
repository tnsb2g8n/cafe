# 自然文の指示を受け、タスクの検索・作成・更新ツールを使って作業するAIエージェント。
# ツール呼び出しのループはSDKのtool runnerに任せている。
class TaskAgent
  Error = ClaudeApi::Error

  MODEL = ClaudeApi::MODEL
  MAX_ITERATIONS = 15
  MAX_PROMPT_LENGTH = 2000
  # 会話の履歴として受け付ける最大メッセージ数と、1件あたりの最大文字数
  MAX_HISTORY_MESSAGES = 20
  MAX_HISTORY_CONTENT_LENGTH = 10_000

  # agentが行った変更1件。kindは :created か :updated
  Action = Data.define(:kind, :task, :changes)
  Result = Data.define(:text, :actions)

  def self.configured? = ClaudeApi.configured?

  def initialize(client: Anthropic::Client.new(timeout: 120))
    @client = client
  end

  # history: これまでの会話。{ role: "user" | "assistant", content: String } の配列で、
  # user から始まり user と assistant が交互に並び、assistant で終わる
  def run(prompt, history: [])
    ClaudeApi.translate_errors("TaskAgent") { run_agent(prompt, history) }
  end

  def self.valid_history?(history)
    return false unless history.is_a?(Array) && history.size.even? && history.size <= MAX_HISTORY_MESSAGES

    history.each_with_index.all? do |message, i|
      message.is_a?(Hash) &&
        message[:role] == (i.even? ? "user" : "assistant") &&
        message[:content].is_a?(String) &&
        message[:content].strip.present? &&
        message[:content].length <= MAX_HISTORY_CONTENT_LENGTH
    end
  end

  private

  def run_agent(prompt, history)
    actions = []
    runner = @client.beta.messages.tool_runner(
      model: MODEL,
      max_tokens: 16_000,
      max_iterations: MAX_ITERATIONS,
      system_: system_prompt,
      output_config: { effort: :medium },
      fallbacks: :default,
      betas: [ ClaudeApi::FALLBACK_BETA ],
      tools: [ ListTasks.new, CreateTask.new(actions), UpdateTask.new(actions) ],
      messages: [ *history.map { { role: it[:role], content: it[:content] } }, { role: "user", content: prompt } ]
    )

    final = nil
    runner.each_message { |message| final = message }

    Result.new(text: final_text(final), actions: actions)
  end

  def system_prompt
    <<~PROMPT
      あなたはタスク管理アプリに組み込まれたアシスタントです。ユーザーの指示に応じて、ツールでタスクを検索・作成・更新します。

      - 今日の日付は #{ClaudeApi.today_description} です。「明日」「来週金曜」などはこの日付を基準に解釈してください。
      - 既存タスクに関する質問や更新の依頼では、推測せず先に list_tasks で現状を確認してください。
      - タスクの削除はできません。頼まれた場合は、できないことを伝え、一覧画面から削除できると案内してください。
      - 指示があいまいで複数の解釈があり得る場合は、変更を行わずに確認の質問を返してください。ユーザーは続けて返答できます。
      - これまでの会話がある場合は、それを踏まえて答えてください。過去のあなたの回答の末尾にある「[行った変更]」は、そのときに実際に行った作成・更新の記録です。ただしタスクはその後に変わっている可能性があるため、現状は list_tasks で確認してください。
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
