require "test_helper"

class TasksControllerTest < ActionDispatch::IntegrationTest
  test "一覧を表示する" do
    get root_url

    assert_response :success
    assert_select ".task", 3
  end

  test "ステータスと検索語で絞り込む" do
    get tasks_url, params: { status: "doing" }
    assert_select ".task", 1
    assert_select ".task-title a", "コードレビュー"

    get tasks_url, params: { q: "コーヒー" }
    assert_select ".task", 1

    get tasks_url, params: { q: "存在しない" }
    assert_select ".task", 0
    assert_select ".empty"
  end

  test "タスクを作成する" do
    assert_difference "Task.count", 1 do
      post tasks_url, params: { task: { title: "買い物", priority: "high", due_on: "2026-12-01" } }
    end

    assert_redirected_to tasks_url
    task = Task.order(:id).last
    assert_equal "買い物", task.title
    assert task.priority_high?
    assert_equal Date.new(2026, 12, 1), task.due_on
  end

  test "タイトルが空なら作成せずエラーを表示する" do
    assert_no_difference "Task.count" do
      post tasks_url, params: { task: { title: "" } }
    end

    assert_response :unprocessable_entity
    assert_select ".errors li", "タイトルを入力してください"
  end

  test "編集画面を表示する" do
    get edit_task_url(tasks(:write_report))

    assert_response :success
    assert_select "input[name='task[title]'][value=?]", "週次レポートを書く"
  end

  test "タスクを更新する" do
    task = tasks(:write_report)

    patch task_url(task), params: { task: { title: "月次レポートを書く", status: "done" } }

    assert_redirected_to tasks_url
    assert_equal "月次レポートを書く", task.reload.title
    assert task.done?
  end

  test "return_toがあれば更新後にそこへ戻る" do
    patch task_url(tasks(:write_report)), params: { task: { status: "doing" }, return_to: "/tasks?status=todo" }

    assert_redirected_to "/tasks?status=todo"
  end

  test "外部サイトへのreturn_toは無視する" do
    patch task_url(tasks(:write_report)), params: { task: { status: "doing" }, return_to: "https://example.com/" }

    assert_redirected_to tasks_url
  end

  test "不正なステータスでは更新しない" do
    task = tasks(:write_report)

    patch task_url(task), params: { task: { status: "unknown" } }

    assert_response :unprocessable_entity
    assert task.reload.todo?
  end

  test "タスクを削除する" do
    assert_difference "Task.count", -1 do
      delete task_url(tasks(:buy_coffee))
    end

    assert_redirected_to tasks_url
  end
end
