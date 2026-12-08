# 気分・食べたいものへの答えと、最近食べたもの・お気に入りをもとに、
# 共働きの3人家族（父・母・子供）が20分以内にラクに作れる晩ごはんの候補をClaudeに提案させる。
# 保存はせず、候補を返すだけ
class DinnerSuggester
  SUGGESTION_COUNT = 3
  FAMILY = "大人2人（父・母）と子供1人の3人家族".freeze
  MAX_MINUTES = 20
  # 献立が続かないよう、何日分の食べた記録をAIに渡すか
  HISTORY_DAYS = 14
  MAX_FAVORITES = 50

  class Suggestion < Anthropic::BaseModel
    required :name, String, doc: "料理名（#{Dish::NAME_MAX_LENGTH}文字以内）"
    required :genre, Anthropic::EnumOf[:japanese, :western, :chinese, :ethnic, :other],
             doc: "ジャンル。japanese=和食, western=洋食, chinese=中華, ethnic=エスニック, other=その他"
    required :cooking_minutes, Integer, doc: "下ごしらえを含む調理時間の目安（分）。#{MAX_MINUTES}以下"
    required :description, String, doc: "どんな料理かを1〜2文で"
    required :reason, String, doc: "今回の答え（気分・食べたいもの）に合う理由を1文で"
    required :ingredients, Anthropic::ArrayOf[String],
             doc: "材料と3人分（大人2・子供1）の分量。1要素に1つ（例: 豚こま肉 300g）。調味料も含める"
    required :steps, Anthropic::ArrayOf[String], doc: "作り方。1要素に1手順で、4手順以内。1手順は短く"
    required :tips, Anthropic::ArrayOf[String],
             doc: "ラクするコツを1〜2個。市販品・カット野菜・レンジの活用や、子供と大人の味の分け方など"
  end

  class Suggestions < Anthropic::BaseModel
    required :suggestions, Anthropic::ArrayOf[Suggestion], doc: "晩ごはんの候補。#{SUGGESTION_COUNT}つ"
  end

  def initialize(client: Anthropic::Client.new(timeout: 90))
    @client = client
  end

  # @param conditions [DinnerConditions]
  # @return [Array<Hash>] 候補。お気に入りと同じ名前のものは dish_id にそのidが入る
  def call(conditions)
    result = ClaudeApi.structured(
      client: @client, label: "DinnerSuggester", system: system_prompt,
      format: Suggestions, content: request_text(conditions), max_tokens: 8_000
    )

    suggestions = result.suggestions.first(SUGGESTION_COUNT).map { normalize(it) }
    favorite_ids = Dish.where(name: suggestions.pluck(:name)).pluck(:name, :id).to_h
    suggestions.map { it.merge(dish_id: favorite_ids[it[:name]]) }
  end

  private

  def normalize(suggestion)
    minutes = suggestion.cooking_minutes.to_i
    {
      name: suggestion.name.to_s.strip.first(Dish::NAME_MAX_LENGTH),
      genre: suggestion.genre.to_s,
      cooking_minutes: minutes.positive? ? [ minutes, Dish::MAX_COOKING_MINUTES ].min : nil,
      description: suggestion.description.to_s.strip,
      reason: suggestion.reason.to_s.strip,
      ingredients: clean(suggestion.ingredients),
      steps: clean(suggestion.steps),
      tips: clean(suggestion.tips)
    }
  end

  def clean(list) = Array(list).map { it.to_s.strip }.compact_blank

  def request_text(conditions)
    <<~TEXT
      # 今日の答え
      - 気分: #{conditions.mood_label}
      - メインの食材: #{conditions.main_label}
      - ジャンル: #{conditions.genre_label}
      - スタイル: #{conditions.style_label}
      - 食べたいもの: #{conditions.request.presence || "特になし"}
      - 避けたいもの: #{conditions.avoid.presence || "なし"}
      #{"- 次のメニューはすでに提案済みなので、別のものにしてください: #{conditions.exclude_names.join("、")}" if conditions.exclude_names.any?}

      # 最近の晩ごはん（新しい順）
      #{recent_meals_text}

      # お気に入りのメニュー（#{MAX_MINUTES}分以内で作れるもの）
      #{favorites_text}
    TEXT
  end

  def recent_meals_text
    meals = Meal.recent.where(eaten_on: (Date.current - HISTORY_DAYS)..Date.current)
    return "記録なし" if meals.empty?

    meals.map { "- #{it.eaten_on.strftime("%-m/%-d")}: #{it.name}" }.join("\n")
  end

  def favorites_text
    dishes = Dish.where(cooking_minutes: nil).or(Dish.where(cooking_minutes: ..MAX_MINUTES)).sorted.limit(MAX_FAVORITES)
    return "登録なし" if dishes.empty?

    dishes.map { "- #{it.name}#{"（#{it.cooking_minutes}分）" if it.cooking_minutes}" }.join("\n")
  end

  def system_prompt
    <<~PROMPT
      あなたは共働き家庭の晩ごはんの献立を一緒に考えるアシスタントです。ユーザーの今日の答えに合う晩ごはんの候補を#{SUGGESTION_COUNT}つ提案してください。

      # 家族と前提
      - #{FAMILY}の晩ごはんです。分量は3人分（大人2・子供1）にしてください。
      - 仕事から帰って疲れていても、何も考えずに作れる「超かんたん」なものにしてください。
        - 下ごしらえを含めて#{MAX_MINUTES}分以内で必ず作れること。
        - 手順は4つ以内、使う鍋やフライパンは1つ（またはレンジだけ）が理想。
        - 材料は調味料を除いて5つ程度まで。スーパーで普通に買えるものだけ。
        - 焼肉のたれ・めんつゆ・合わせ調味料の素・カット野菜・冷凍食品などの市販品は積極的に使ってかまいません。
        - 揚げ物、細かい飾り切り、火加減の見極めが難しい料理は避けてください。
      - 子供も一緒に食べられるようにしてください（辛すぎない、骨が少ない、食べやすい大きさ）。辛味などは大人だけ後から足す工夫をコツに書いてください。

      # 選び方
      - 今日は #{ClaudeApi.today_description} です。季節に合った料理を優先してください。
      - 「おまかせ」の項目は自由に選んでかまいません。避けたいものは材料にも使わないでください。
      - 最近食べたものと同じ料理や、似た料理が続かないようにしてください。
      - 条件に合うなら、候補のうち1つまではお気に入りのメニューから選んでかまいません。その場合は料理名をお気に入りと同じ表記にしてください。
      - #{SUGGESTION_COUNT}つの候補は、主な食材や味付けが重ならないよう変化をつけてください。
    PROMPT
  end
end
