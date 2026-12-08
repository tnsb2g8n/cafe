# お気に入りのメニュー。AIの提案から保存するか、自分で登録する
class Dish < ApplicationRecord
  NAME_MAX_LENGTH = 50
  MAX_COOKING_MINUTES = 600

  enum :genre, { japanese: "japanese", western: "western", chinese: "chinese", ethnic: "ethnic", other: "other" },
       default: :other, validate: true

  has_many :meals, dependent: :nullify

  normalizes :name, with: -> { it.strip }

  validates :name, presence: true, length: { maximum: NAME_MAX_LENGTH }, uniqueness: true
  validates :description, length: { maximum: 500 }
  validates :ingredients, :steps, length: { maximum: 2000 }
  validates :cooking_minutes,
            numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: MAX_COOKING_MINUTES },
            allow_nil: true

  scope :sorted, -> { order(:name) }

  def ingredient_list = lines(ingredients)
  def step_list = lines(steps)

  private

  def lines(text) = text.to_s.lines.map(&:strip).compact_blank
end
