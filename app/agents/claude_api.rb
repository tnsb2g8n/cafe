# Claude API を使う機能（TaskAgent / TaskSearch）で共通の設定とエラー変換
module ClaudeApi
  MODEL = :"claude-opus-5-5"
  # 安全分類器に拒否された場合はサーバー側で代替モデルに再実行させる
  FALLBACK_BETA = "server-side-fallback-2026-07-01"

  # 利用者にそのまま見せられるメッセージを持つエラー
  class Error < StandardError; end

  def self.configured?
    ENV["ANTHROPIC_API_KEY"].present?
  end

  # 1回の呼び出しで、formatに指定した Anthropic::BaseModel の形の回答を受け取る（構造化出力）
  def self.structured(client:, label:, system:, format:, content:, max_tokens: 4_000)
    translate_errors(label) do
      message = client.beta.messages.create(
        model: MODEL,
        max_tokens: max_tokens,
        system_: system,
        output_config: { effort: :low, format: format },
        fallbacks: :default,
        betas: [ FALLBACK_BETA ],
        messages: [ { role: "user", content: content } ]
      )

      case message.stop_reason
      when :refusal
        raise Error, "この内容にはAIが応答できませんでした。言い方を変えてお試しください。"
      when :max_tokens
        raise Error, "AIの応答が途中で切れました。入力を短くしてお試しください。"
      end

      message.parsed_output or raise Error, "AIの応答を読み取れませんでした。"
    end
  end

  def self.today_description
    "#{Date.current.iso8601}（#{%w[日 月 火 水 木 金 土][Date.current.wday]}曜日）"
  end

  # SDKの例外を利用者向けのメッセージに変換する
  def self.translate_errors(label)
    yield
  rescue Anthropic::Errors::AuthenticationError, Anthropic::Errors::PermissionDeniedError
    raise Error, "APIキーが無効か、権限がありません。ANTHROPIC_API_KEY を確認してください。"
  rescue Anthropic::Errors::RateLimitError
    raise Error, "APIの利用上限に達しました。しばらく待ってからもう一度お試しください。"
  rescue Anthropic::Errors::APIConnectionError
    raise Error, "AIサービスに接続できませんでした。ネットワークを確認してもう一度お試しください。"
  rescue Anthropic::Errors::APIStatusError => e
    Rails.logger.error("#{label} API error: #{e.class} #{e.message}")
    raise Error, "AIサービスでエラーが発生しました（#{e.status}）。"
  end
end
