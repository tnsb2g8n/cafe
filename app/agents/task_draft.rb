# 自然文のメモ（例:「明日までに田中さんに見積もり送る、急ぎ」）から、新規タスクの入力内容をClaudeに作らせる。
# 保存はせず、フォームに入れる下書きを返すだけ
class TaskDraft
  MAX_TEXT_LENGTH = 1000

  class Fields < Anthropic::BaseModel
    required :title, String, doc: "タスクのタイトル。何をするかが分かる簡潔な文（#{Task::TITLE_MAX_LENGTH}文字以内）"
    optional :description, String,
             doc: "補足説明。メモに相手・目的・条件などタイトルに入らない情報があれば書く。なければ省略"
    optional :priority, Anthropic::EnumOf[:low, :medium, :high],
             doc: "優先度。「急ぎ」「至急」などは high、「いつか」「余裕があれば」などは low。手がかりがなければ省略"
    optional :due_on, String, doc: "期限。YYYY-MM-DD。メモに期限の手がかりがなければ省略"
  end

  def initialize(client: Anthropic::Client.new(timeout: 60))
    @client = client
  end

  # @return [Hash] title / description / priority / due_on（値がない項目は nil）
  def call(text)
    fields = ClaudeApi.structured(
      client: @client, label: "TaskDraft", system: system_prompt, format: Fields, content: text.to_s.strip
    )

    {
      title: fields.title.to_s.strip.first(Task::TITLE_MAX_LENGTH),
      description: fields.description.presence,
      priority: fields.priority&.to_s,
      due_on: parse_date(fields.due_on)&.iso8601
    }
  end

  private

  def parse_date(value)
    Date.iso8601(value) if value.present?
  rescue Date::Error
    nil
  end

  def system_prompt
    <<~PROMPT
      あなたはタスク管理アプリの入力補助です。ユーザーが書いたメモから、新規タスク1件分の入力内容を作ってください。

      - 今日の日付は #{ClaudeApi.today_description} です。「明日」「来週金曜」などはこの日付を基準に具体的な日付にしてください。週は月曜始まりとします。
      - メモに書かれていないことは推測で足さないでください。
      - メモが複数の作業を含む場合も、主な作業1件にまとめてください。
    PROMPT
  end
end
