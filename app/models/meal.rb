# 晩ごはんに食べたもの（または今夜食べると決めたもの）。1日1件
class Meal < ApplicationRecord
  belongs_to :dish, optional: true

  normalizes :name, with: -> { it.strip }

  validates :name, presence: true, length: { maximum: Dish::NAME_MAX_LENGTH }
  validates :eaten_on, presence: true, uniqueness: true

  scope :recent, -> { order(eaten_on: :desc) }

  # その日の晩ごはんを決める。すでに決まっていれば置き換える
  def self.decide(eaten_on:, name:, dish: nil)
    meal = find_or_initialize_by(eaten_on: eaten_on)
    meal.assign_attributes(name: name, dish: dish)
    meal.save
    meal
  end
end
