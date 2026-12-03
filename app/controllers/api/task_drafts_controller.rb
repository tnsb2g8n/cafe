module Api
  # 自然文のメモから新規タスクの入力内容（下書き）をAIで作る。保存はしない
  class TaskDraftsController < ApplicationController
    def create
      text = params[:text].to_s.strip

      if !ClaudeApi.configured?
        render_error "AIで下書きを作るには ANTHROPIC_API_KEY の設定が必要です。.env に設定してコンテナを再起動してください。", :service_unavailable
      elsif text.blank?
        render_error "メモを入力してください。", :unprocessable_entity
      elsif text.length > TaskDraft::MAX_TEXT_LENGTH
        render_error "メモは#{TaskDraft::MAX_TEXT_LENGTH}文字以内で入力してください。", :unprocessable_entity
      else
        render json: TaskDraft.new.call(text)
      end
    rescue ClaudeApi::Error => e
      render_error e.message, :bad_gateway
    end

    private

    def render_error(message, status)
      render json: { error: message }, status: status
    end
  end
end
