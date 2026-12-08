class ApplicationController < ActionController::API
  include ActionController::HttpAuthentication::Token::ControllerMethods

  # 本番ではRailsのURLが公開されるため、API_TOKEN を知っている呼び出し元（Next.jsのサーバー）だけを受け付ける。
  # API_TOKEN が未設定なら（開発・テスト）認証しない
  before_action :authenticate_api_client

  rescue_from ActiveRecord::RecordNotFound do
    render json: { error: "見つかりませんでした" }, status: :not_found
  end

  rescue_from ActionController::ParameterMissing do |e|
    render json: { error: e.message }, status: :bad_request
  end

  private

  def authenticate_api_client
    expected = ENV["API_TOKEN"]
    return if expected.blank?

    authenticate_or_request_with_http_token do |token, _options|
      ActiveSupport::SecurityUtils.secure_compare(token, expected)
    end
  end

  def render_errors(record)
    render json: { errors: record.errors.full_messages }, status: :unprocessable_entity
  end
end
