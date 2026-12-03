# APIで返すタスクのJSON表現
module TaskSerializer
  ATTRIBUTES = %i[id title description status priority due_on created_at updated_at].freeze

  def self.call(task)
    task.slice(*ATTRIBUTES).merge(overdue: task.overdue?)
  end
end
