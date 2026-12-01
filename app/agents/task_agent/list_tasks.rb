class TaskAgent
  class ListTasks < Anthropic::BaseTool
    LIMIT = 50

    class Input < Anthropic::BaseModel
      optional :status, Anthropic::EnumOf[:todo, :doing, :done],
               doc: "絞り込むステータス。todo=未着手, doing=進行中, done=完了。省略すると全ステータス"
      optional :query, String, doc: "タイトル・詳細に対する部分一致の検索語。省略すると絞り込まない"
    end

    doc "タスクを期限の近い順に最大#{LIMIT}件取得する。既存タスクについて答える前や、更新対象のidを調べるときに呼ぶ。"
    input_schema Input

    def call(input)
      scope = Task.search(input.query).with_status(input.status.to_s)
      tasks = scope.sorted_by("due").limit(LIMIT).map do |task|
        task.slice(:id, :title, :description, :status, :priority, :due_on).merge(overdue: task.overdue?)
      end

      { total: scope.count, tasks: tasks }.to_json
    end
  end
end
