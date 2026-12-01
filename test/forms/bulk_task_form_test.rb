require "test_helper"

class BulkTaskFormTest < ActiveSupport::TestCase
  test "1行につき1タスクを共通の優先度・期限で作成する" do
    form = BulkTaskForm.new(titles: "牛乳を買う\n\n  卵を買う  \r\n", priority: "high", due_on: "2026-12-01")

    assert_difference "Task.count", 2 do
      assert form.save
    end

    created = Task.order(:id).last(2)
    assert_equal %w[牛乳を買う 卵を買う], created.map(&:title)
    assert created.all?(&:priority_high?)
    assert created.all?(&:todo?)
    assert_equal [ Date.new(2026, 12, 1) ], created.map(&:due_on).uniq
  end

  test "優先度と期限は省略できる" do
    form = BulkTaskForm.new(titles: "掃除する")

    assert form.save
    task = Task.order(:id).last
    assert task.priority_medium?
    assert_nil task.due_on
  end

  test "タイトルが空行だけなら保存しない" do
    form = BulkTaskForm.new(titles: " \n\n")

    assert_no_difference "Task.count" do
      assert_not form.save
    end
    assert_includes form.errors.full_messages, "タイトルを入力してください"
  end

  test "不正な行が1つでもあれば全件保存せず、行番号を伝える" do
    form = BulkTaskForm.new(titles: "正常なタスク\n#{"a" * 101}")

    assert_no_difference "Task.count" do
      assert_not form.save
    end
    assert_equal [ "2行目: タイトルは100文字以内で入力してください" ], form.errors[:base]
  end

  test "上限を超える件数は保存しない" do
    form = BulkTaskForm.new(titles: Array.new(BulkTaskForm::MAX_TASKS + 1) { |i| "タスク#{i}" }.join("\n"))

    assert_not form.save
    assert form.errors[:titles].any?
  end

  test "不正な優先度は保存しない" do
    form = BulkTaskForm.new(titles: "タスク", priority: "urgent")

    assert_not form.save
    assert form.errors[:priority].any?
  end
end
