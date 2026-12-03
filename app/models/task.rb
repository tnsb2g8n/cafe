class Task < ApplicationRecord
  TITLE_MAX_LENGTH = 100

  SORTS = {
    "created" => [ { created_at: :desc } ],
    "due" => [ arel_table[:due_on].asc.nulls_last, { created_at: :desc } ],
    "priority" => [ { priority: :desc, created_at: :desc } ]
  }.freeze

  enum :status, { todo: 0, doing: 1, done: 2 }, default: :todo, validate: true
  enum :priority, { low: 0, medium: 1, high: 2 }, prefix: true, default: :medium, validate: true

  validates :title, presence: true, length: { maximum: TITLE_MAX_LENGTH }
  validates :description, length: { maximum: 2000 }

  scope :search, ->(query) {
    next all if query.blank?

    where("title ILIKE :q OR description ILIKE :q", q: "%#{sanitize_sql_like(query.strip)}%")
  }
  # いずれかの語がタイトルか詳細に含まれるもの（AI検索で類義語をまとめて渡す用）
  scope :search_any, ->(words) {
    words = Array(words).map { it.to_s.strip }.compact_blank
    next all if words.empty?

    words.map { search(it) }.reduce(:or)
  }
  scope :with_status, ->(status) { statuses.key?(status) ? where(status: status) : all }
  scope :overdue, -> { where(due_on: ...Date.current).where.not(status: :done) }
  scope :sorted_by, ->(key) { order(*SORTS.fetch(key.to_s, SORTS["created"])) }

  def overdue?
    due_on.present? && due_on < Date.current && !done?
  end
end
