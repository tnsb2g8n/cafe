class TaskAgent
  class UpdateTask < Anthropic::BaseTool
    class Input < Anthropic::BaseModel
      required :id, Integer, doc: "更新するタスクのid（list_tasks で確認できる）"
      optional :title, String, doc: "新しいタイトル"
      optional :description, String, doc: "新しい補足説明"
      optional :status, Anthropic::EnumOf[:todo, :doing, :done], doc: "todo=未着手, doing=進行中, done=完了"
      optional :priority, Anthropic::EnumOf[:low, :medium, :high], doc: "優先度"
      optional :due_on, String, doc: "新しい期限。YYYY-MM-DD 形式"
    end

    doc "既存のタスク1件を更新する。変更したい項目だけを指定する。"
    input_schema Input

    def initialize(actions)
      @actions = actions
    end

    def call(input)
      attributes = input.to_h.except(:id).compact
      attributes[:due_on] = Date.iso8601(attributes[:due_on]) if attributes[:due_on]

      task = Task.find(input.id)
      task.update!(attributes)
      changes = task.saved_changes.keys - [ "updated_at" ]
      @actions << Action.new(kind: :updated, task: task, changes: changes) if changes.any?
      task.slice(:id, :title, :description, :status, :priority, :due_on).to_json
    end
  end
end
