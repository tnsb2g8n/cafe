module TasksHelper
  def status_label(status)
    t("enums.task.status.#{status}")
  end

  def priority_label(priority)
    t("enums.task.priority.#{priority}")
  end

  def status_options
    Task.statuses.keys.map { |key| [ status_label(key), key ] }
  end

  def priority_options
    Task.priorities.keys.map { |key| [ priority_label(key), key ] }
  end

  def sort_options
    [ [ "作成日が新しい順", "created" ], [ "期限が近い順", "due" ], [ "優先度が高い順", "priority" ] ]
  end

  # 絞り込み条件を保ったまま一覧へのリンクを作る
  def filtered_tasks_path(overrides = {})
    tasks_path(params.permit(:q, :status, :sort).to_h.symbolize_keys.merge(overrides).compact_blank)
  end
end
