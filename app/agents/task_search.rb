# 自然文の検索文（例:「来週までの優先度が高い未完了タスク」）を、Claudeで検索条件に変換して
# タスクを絞り込む。Claudeは条件を作るだけで、絞り込み自体はDBで行う。
class TaskSearch
  MAX_QUERY_LENGTH = 200
  MAX_KEYWORDS = 5
  # 並び順やステータスのタブを切り替えるたびにAPIを呼ばないよう、変換結果をしばらく使い回す
  CACHE_TTL = 10.minutes

  class Filters < Anthropic::BaseModel
    required :summary, String,
             doc: "解釈した検索条件の日本語での要約。例: 「期限が12/8までで優先度が高い、未完了のタスク」"
    optional :keywords, Anthropic::ArrayOf[String],
             doc: "タイトル・詳細に部分一致させる語。どれか1つに一致すれば該当とする。" \
                  "表記ゆれや言い換え（例: レビュー/review/確認）も含めて#{MAX_KEYWORDS}語まで。内容で絞らない場合は省略"
    optional :statuses, Anthropic::ArrayOf[Anthropic::EnumOf[:todo, :doing, :done]],
             doc: "対象のステータス。todo=未着手, doing=進行中, done=完了。「未完了」は todo と doing。指定がなければ省略"
    optional :priorities, Anthropic::ArrayOf[Anthropic::EnumOf[:low, :medium, :high]],
             doc: "対象の優先度。指定がなければ省略"
    optional :due_from, String, doc: "期限の下限（この日を含む）。YYYY-MM-DD"
    optional :due_to, String, doc: "期限の上限（この日を含む）。YYYY-MM-DD"
    optional :overdue, Anthropic::Boolean, doc: "true なら期限切れ（期限が今日より前で未完了）のタスクだけ"
  end

  Result = Data.define(:summary, :scope)

  def initialize(client: Anthropic::Client.new(timeout: 60))
    @client = client
  end

  def call(query)
    query = query.to_s.strip
    filters = Rails.cache.fetch([ "task_search", Date.current.iso8601, query ], expires_in: CACHE_TTL) do
      request_filters(query)
    end

    Result.new(summary: filters[:summary], scope: scope_for(filters))
  end

  private

  def request_filters(query)
    ClaudeApi.structured(
      client: @client, label: "TaskSearch", system: system_prompt, format: Filters, content: query
    ).to_h
  end

  def scope_for(filters)
    scope = Task.search_any(Array(filters[:keywords]).first(MAX_KEYWORDS))
    scope = scope.where(status: filters[:statuses]) if filters[:statuses].present?
    scope = scope.where(priority: filters[:priorities]) if filters[:priorities].present?

    due_from = parse_date(filters[:due_from])
    due_to = parse_date(filters[:due_to])
    scope = scope.where(due_on: due_from..due_to) if due_from || due_to
    scope = scope.overdue if filters[:overdue]
    scope
  end

  def parse_date(value)
    Date.iso8601(value) if value.present?
  rescue Date::Error
    nil
  end

  def system_prompt
    <<~PROMPT
      あなたはタスク管理アプリの検索機能です。ユーザーが自然文で書いた検索文を、タスクを絞り込む条件に変換してください。

      タスクの項目: タイトル、詳細、ステータス（未着手/進行中/完了）、優先度（低/中/高）、期限（日付、なしもあり）

      - 今日の日付は #{ClaudeApi.today_description} です。「今週」「来週金曜まで」などはこの日付を基準に具体的な日付にしてください。週は月曜始まりとします。
      - 検索文で触れられていない条件は省略してください。条件を推測で足さないでください。
      - 「〜関連」「〜について」のような内容の指定はキーワードにし、タスク名に使われそうな言い換えも加えてください。
      - 検索文がタスク検索として意味をなさない場合は、条件をすべて省略し、要約でそのことを伝えてください。
    PROMPT
  end
end
