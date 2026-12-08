# APIで返す食べた記録のJSON表現
module MealSerializer
  def self.call(meal)
    meal.slice(:id, :name, :eaten_on, :dish_id)
  end
end
