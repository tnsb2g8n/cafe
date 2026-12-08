module Api
  # 晩ごはんに食べたもの（今夜の晩ごはんを決めたものを含む）
  class MealsController < ApplicationController
    LIMIT = 60

    # today: Railsのタイムゾーンでの今日。画面で「今夜の晩ごはん」を見分けるのに使う
    def index
      meals = Meal.recent.limit(LIMIT)
      render json: { meals: meals.map { MealSerializer.call(it) }, today: Date.current }
    end

    # その日の晩ごはんを決める。同じ日がすでに決まっていれば置き換える（eaten_on 省略時は今日）
    def create
      attributes = params.expect(meal: %i[name eaten_on dish_id])
      dish = Dish.find(attributes[:dish_id]) if attributes[:dish_id].present?
      name = attributes[:name].presence || dish&.name
      meal = Meal.decide(eaten_on: attributes[:eaten_on].presence || Date.current, name: name, dish: dish)

      if meal.errors.empty?
        render json: MealSerializer.call(meal), status: :created
      else
        render_errors(meal)
      end
    end

    def destroy
      Meal.find(params[:id]).destroy!
      head :no_content
    end
  end
end
