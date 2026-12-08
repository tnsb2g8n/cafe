require "test_helper"

class DinnerConditionsTest < ActiveSupport::TestCase
  test "空の項目はおまかせ" do
    conditions = DinnerConditions.new(mood: "", main: "fish")

    assert conditions.valid?
    assert_equal "おまかせ", conditions.mood_label
    assert_equal "魚", conditions.main_label
  end

  test "選択肢にない値は不正" do
    conditions = DinnerConditions.new(genre: "french")

    assert_not conditions.valid?
    assert_includes conditions.errors.full_messages, "ジャンルは一覧にありません"
  end
end
