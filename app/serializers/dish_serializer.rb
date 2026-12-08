# APIで返すお気に入りメニューのJSON表現
module DishSerializer
  ATTRIBUTES = %i[id name description genre cooking_minutes created_at updated_at].freeze

  def self.call(dish)
    dish.slice(*ATTRIBUTES).merge(ingredients: dish.ingredient_list, steps: dish.step_list)
  end
end
