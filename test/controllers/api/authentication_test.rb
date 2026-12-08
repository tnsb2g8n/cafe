require "test_helper"

class Api::AuthenticationTest < ActionDispatch::IntegrationTest
  setup { ENV["API_TOKEN"] = "secret-token" }
  teardown { ENV.delete("API_TOKEN") }

  test "API_TOKEN を設定するとトークンなしのリクエストは401" do
    get api_dishes_url

    assert_response :unauthorized
  end

  test "間違ったトークンは401" do
    get api_dishes_url, headers: { "Authorization" => "Bearer wrong" }

    assert_response :unauthorized
  end

  test "正しいトークンなら使える" do
    get api_dishes_url, headers: { "Authorization" => "Bearer secret-token" }

    assert_response :success
  end

  test "ヘルスチェックはトークンなしで使える" do
    get rails_health_check_url

    assert_response :success
  end
end
