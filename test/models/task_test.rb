require "test_helper"

class TaskTest < ActiveSupport::TestCase
  test "デフォルトは未着手・優先度中" do
    task = Task.new(title: "新しいタスク")

    assert task.valid?
    assert task.todo?
    assert task.priority_medium?
  end

  test "タイトルは必須で100文字まで" do
    assert_not Task.new(title: " ").valid?
    assert Task.new(title: "a" * 100).valid?
    assert_not Task.new(title: "a" * 101).valid?
  end

  test "不正なステータスはバリデーションエラーになる" do
    task = Task.new(title: "タスク", status: "unknown")

    assert_not task.valid?
    assert task.errors[:status].any?
  end

  test "searchはタイトルと詳細を部分一致で探す" do
    assert_equal [ tasks(:write_report) ], Task.search("レポート").to_a
    assert_equal [ tasks(:write_report) ], Task.search("進捗").to_a
    assert_equal 3, Task.search("").count
  end

  test "searchはLIKEのワイルドカードをエスケープする" do
    assert_empty Task.search("%")
  end

  test "with_statusは不明な値なら絞り込まない" do
    assert_equal [ tasks(:review_code) ], Task.with_status("doing").to_a
    assert_equal 3, Task.with_status("unknown").count
    assert_equal 3, Task.with_status(nil).count
  end

  test "sorted_byは期限・優先度で並べ替える" do
    Task.create!(title: "期限なし")

    assert_equal tasks(:buy_coffee), Task.sorted_by("due").first
    assert_equal "期限なし", Task.sorted_by("due").last.title
    assert_equal tasks(:write_report), Task.sorted_by("priority").first
    assert_equal "期限なし", Task.sorted_by("unknown").first.title
  end

  test "overdue?は期限を過ぎた未完了タスクだけtrue" do
    assert tasks(:review_code).overdue?
    assert_not tasks(:write_report).overdue?
    assert_not tasks(:buy_coffee).overdue?
    assert_not Task.new(title: "期限なし").overdue?
  end
end
