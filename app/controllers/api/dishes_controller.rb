module Api
  # お気に入りのメニュー
  class DishesController < ApplicationController
    before_action :set_dish, only: %i[show update destroy]

    def index
      render json: Dish.sorted.map { DishSerializer.call(it) }
    end

    def show
      render json: DishSerializer.call(@dish)
    end

    def create
      dish = Dish.new(dish_params)

      if dish.save
        render json: DishSerializer.call(dish), status: :created
      else
        render_errors(dish)
      end
    end

    def update
      if @dish.update(dish_params)
        render json: DishSerializer.call(@dish)
      else
        render_errors(@dish)
      end
    end

    def destroy
      @dish.destroy!
      head :no_content
    end

    private

    def set_dish
      @dish = Dish.find(params[:id])
    end

    # ingredients / steps は1行1項目の文字列か、配列で受け付ける
    def dish_params
      attributes = params.expect(dish: [ :name, :description, :genre, :cooking_minutes, :ingredients, :steps,
                                         { ingredients: [], steps: [] } ])
      %i[ingredients steps].each do |key|
        attributes[key] = attributes[key].join("\n") if attributes[key].is_a?(Array)
      end
      attributes
    end
  end
end
