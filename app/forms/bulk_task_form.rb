# 複数のタスクをまとめて登録するフォーム。
# テーブルを持たず、入力値の検証と複数レコードの保存を1つにまとめる。
class BulkTaskForm
  include ActiveModel::Model
  include ActiveModel::Attributes

  MAX_TASKS = 20

  attribute :titles, :string
  attribute :priority, :string, default: "medium"
  attribute :due_on, :date

  validates :titles, presence: true
  validates :priority, inclusion: { in: Task.priorities.keys }
  validate :number_of_tasks_within_limit
  validate :each_title_is_valid

  # 1行を1タスクのタイトルとして扱う。空行は無視する
  def title_lines
    titles.to_s.lines.map(&:strip).compact_blank
  end

  def save
    return false if invalid?

    Task.transaction { build_tasks.each(&:save!) }
    true
  end

  private

  def build_tasks
    title_lines.map { |title| Task.new(title: title, priority: priority, due_on: due_on) }
  end

  def number_of_tasks_within_limit
    return if title_lines.size <= MAX_TASKS

    errors.add(:titles, "は#{MAX_TASKS}件以内で入力してください（現在#{title_lines.size}件）")
  end

  # タイトルのルールはTaskモデルに任せ、どの行が問題かを添えて伝える
  def each_title_is_valid
    build_tasks.each.with_index(1) do |task, line_number|
      task.validate
      task.errors.full_messages_for(:title).each do |message|
        errors.add(:base, "#{line_number}行目: #{message}")
      end
    end
  end
end
