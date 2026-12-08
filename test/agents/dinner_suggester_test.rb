require "test_helper"

class DinnerSuggesterTest < ActiveSupport::TestCase
  include AnthropicStub

  def suggestion(name, **overrides)
    {
      name: name, genre: "japanese", cooking_minutes: 15, description: "説明", reason: "理由",
      ingredients: [ "豚肉 300g" ], steps: [ "焼く" ], tips: [ "カット野菜を使う" ]
    }.merge(overrides)
  end

  def conditions(**attributes)
    DinnerConditions.new(attributes)
  end

  test "候補を返し、お気に入りと同じ名前のものには dish_id を付ける" do
    stub_claude(claude_text({ suggestions: [ suggestion("豚の生姜焼き"), suggestion("親子丼") ] }.to_json))

    result = DinnerSuggester.new.call(conditions(mood: "hearty"))

    assert_equal %w[豚の生姜焼き 親子丼], result.pluck(:name)
    assert_equal [ dishes(:ginger_pork).id, nil ], result.pluck(:dish_id)
    assert_equal [ "カット野菜を使う" ], result.first[:tips]
  end

  test "多すぎる候補は切り詰め、おかしな値は整える" do
    many = Array.new(5) { suggestion("料理#{it}") }
    many[0] = suggestion(" #{"あ" * 80} ", cooking_minutes: 0, steps: [ "", " 焼く " ])
    stub_claude(claude_text({ suggestions: many }.to_json))

    result = DinnerSuggester.new.call(conditions)

    assert_equal DinnerSuggester::SUGGESTION_COUNT, result.size
    assert_equal Dish::NAME_MAX_LENGTH, result.first[:name].length
    assert_nil result.first[:cooking_minutes]
    assert_equal [ "焼く" ], result.first[:steps]
  end

  test "答え・家族構成・時間・最近の晩ごはん・お気に入りを渡す" do
    stub_claude(claude_text({ suggestions: [ suggestion("親子丼") ] }.to_json))

    DinnerSuggester.new.call(
      conditions(mood: "warm", main: "meat", style: "bowl", request: "卵とじ", exclude: [ "オムライス" ])
    )

    body = claude_request_body(1)
    content = body.dig("messages", 0, "content")
    assert_includes content, "気分: あったまりたい"
    assert_includes content, "メインの食材: 肉"
    assert_includes content, "ジャンル: おまかせ"
    assert_includes content, "スタイル: 丼・ワンプレート"
    assert_includes content, "卵とじ"
    assert_includes content, "オムライス"
    assert_includes content, "カレーライス"
    assert_not_includes content, "すき焼き", "#{DinnerSuggester::HISTORY_DAYS}日より前の記録は渡さない"
    assert_includes content, "豚の生姜焼き（20分）"
    assert_not_includes content, "ビーフシチュー", "#{DinnerSuggester::MAX_MINUTES}分を超えるお気に入りは渡さない"

    assert_includes body["system"], "3人家族"
    assert_includes body["system"], "#{DinnerSuggester::MAX_MINUTES}分以内"
    assert_includes body["system"], Date.current.iso8601
    assert_equal "json_schema", body.dig("output_config", "format", "type")
  end
end
