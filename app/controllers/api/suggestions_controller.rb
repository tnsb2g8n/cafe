module Api
  # 質問への答えに合う今夜の晩ごはんの候補をAIで作る。保存はしない
  class SuggestionsController < ApplicationController
    def create
      conditions = DinnerConditions.new(conditions_params)

      if !ClaudeApi.configured?
        render json: { error: "AIの提案を使うには ANTHROPIC_API_KEY の設定が必要です。.env に設定してコンテナを再起動してください。" },
               status: :service_unavailable
      elsif conditions.invalid?
        render_errors(conditions)
      else
        render json: { suggestions: DinnerSuggester.new.call(conditions) }
      end
    rescue ClaudeApi::Error => e
      render json: { error: e.message }, status: :bad_gateway
    end

    private

    def conditions_params
      params.fetch(:conditions, {}).permit(:mood, :main, :genre, :style, :request, :avoid, exclude: [])
    end
  end
end
