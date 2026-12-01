class Task < ApplicationRecord
  SORTS = {
    "created" => [ { created_at: :desc } ],
    "due" => [ arel_table[:due_on].asc.nulls_last, { created_at: :desc } ],
    "priority" => [ { priority: :desc, created_at: :desc } ]
  }.freeze

  enum :status, { todo: 0, doing: 1, done: 2 }, default: :todo, validate: true
  enum :priority, { low: 0, medium: 1, high: 2 }, prefix: true, default: :medium, validate: true

  validates :title, presence: true, length: { maximum: 100 }
  validates :description, length: { maximum: 2000 }

  scope :search, ->(query) {
    next all if query.blank?

    where("title ILIKE :q OR description ILIKE :q", q: "%#{sanitize_sql_like(query.strip)}%")
  }
  scope :with_status, ->(status) { statuses.key?(status) ? where(status: status) : all }
  scope :sorted_by, ->(key) { order(*SORTS.fetch(key.to_s, SORTS["created"])) }

  def overdue?
    due_on.present? && due_on < Date.current && !done?
  end
end
