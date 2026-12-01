class AssistantsController < ApplicationController
  def show
  end

  def create
    @prompt = params[:prompt].to_s.strip
    run_agent if valid_request?

    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.update("assistant_result", partial: "result") }
      format.html { render :show }
    end
  end

  private

  def run_agent
    @result = TaskAgent.new.run(@prompt)
  rescue TaskAgent::Error => e
    @error = e.message
  end

  def valid_request?
    @error =
      if !TaskAgent.configured?
        "ANTHROPIC_API_KEY が設定されていません。.env に設定してコンテナを再起動してください。"
      elsif @prompt.blank?
        "指示を入力してください。"
      elsif @prompt.length > TaskAgent::MAX_PROMPT_LENGTH
        "指示は#{TaskAgent::MAX_PROMPT_LENGTH}文字以内で入力してください。"
      end

    @error.nil?
  end
end
