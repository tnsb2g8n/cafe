module Api
  class AssistantsController < ApplicationController
    def create
      prompt = params[:prompt].to_s.strip
      history = history_params

      if !TaskAgent.configured?
        render_error "ANTHROPIC_API_KEY が設定されていません。.env に設定してコンテナを再起動してください。", :service_unavailable
      elsif prompt.blank?
        render_error "指示を入力してください。", :unprocessable_entity
      elsif prompt.length > TaskAgent::MAX_PROMPT_LENGTH
        render_error "指示は#{TaskAgent::MAX_PROMPT_LENGTH}文字以内で入力してください。", :unprocessable_entity
      elsif !TaskAgent.valid_history?(history)
        render_error "会話の履歴が不正か、長すぎます。「新しい会話」から始め直してください。", :unprocessable_entity
      else
        render json: serialize(TaskAgent.new.run(prompt, history: history))
      end
    rescue TaskAgent::Error => e
      render_error e.message, :bad_gateway
    end

    private

    def render_error(message, status)
      render json: { error: message }, status: status
    end

    # [{ role:, content: }, ...]。形が不正なら nil（valid_history? で弾く）
    def history_params
      history = params.fetch(:history, [])
      return nil unless history.is_a?(Array)

      history.map do |message|
        return nil unless message.is_a?(ActionController::Parameters)

        message.permit(:role, :content).to_h.symbolize_keys
      end
    end

    def serialize(result)
      actions = result.actions.map do |action|
        {
          kind: action.kind,
          task: action.task.slice(:id, :title),
          changes: action.changes.map { Task.human_attribute_name(it) }
        }
      end

      # history_content: 次のリクエストで会話の履歴として送り返してもらう、この回答の内容
      { text: result.text, actions: actions, history_content: history_content(result.text, actions) }
    end

    def history_content(text, actions)
      return text.presence || "（回答なし）" if actions.empty?

      lines = actions.map do |action|
        kind = action[:kind] == :created ? "作成" : "更新"
        changes = action[:changes].any? ? "（#{action[:changes].join("・")}）" : ""
        "- #{kind}: id=#{action[:task]["id"]} #{action[:task]["title"]}#{changes}"
      end
      [ text.presence, "[行った変更]\n#{lines.join("\n")}" ].compact.join("\n\n")
    end
  end
end
