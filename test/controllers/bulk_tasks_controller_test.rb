require "test_helper"

class BulkTasksControllerTest < ActionDispatch::IntegrationTest
  test "入力画面を表示する" do
    get new_bulk_task_url

    assert_response :success
    assert_select "textarea[name='bulk_task[titles]']"
  end

  test "まとめて作成して一覧に戻る" do
    assert_difference "Task.count", 2 do
      post bulk_tasks_url, params: { bulk_task: { titles: "A\nB", priority: "low", due_on: "" } }
    end

    assert_redirected_to tasks_url
    assert_equal "2件のタスクを作成しました", flash[:notice]
  end

  test "エラー時は入力内容を残して再表示する" do
    assert_no_difference "Task.count" do
      post bulk_tasks_url, params: { bulk_task: { titles: "OK\n#{"a" * 101}", priority: "low" } }
    end

    assert_response :unprocessable_entity
    assert_select ".errors li", "2行目: タイトルは100文字以内で入力してください"
    assert_select "textarea[name='bulk_task[titles]']", /OK/
  end
end
