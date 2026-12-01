class TaskAgent
  class CreateTask < Anthropic::BaseTool
    class Input < Anthropic::BaseModel
      required :title, String, doc: "タスクのタイトル（100文字以内）"
      optional :description, String, doc: "補足説明"
      optional :priority, Anthropic::EnumOf[:low, :medium, :high], doc: "優先度。省略時は medium"
      optional :due_on, String, doc: "期限。YYYY-MM-DD 形式"
    end

    doc "タスクを1件、未着手の状態で新規作成する。"
    input_schema Input

    def initialize(actions)
      @actions = actions
    end

    def call(input)
      attributes = input.to_h.compact
      attributes[:due_on] = Date.iso8601(attributes[:due_on]) if attributes[:due_on]

      task = Task.create!(attributes)
      @actions << Action.new(kind: :created, task: task, changes: [])
      task.slice(:id, :title, :status, :priority, :due_on).to_json
    end
  end
end
