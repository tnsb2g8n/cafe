# Task Manager

Rails 8 + PostgreSQL のタスク管理アプリ。開発環境は Docker Compose で動かす。

## 起動

```sh
docker compose up
```

http://localhost:3001 を開く。初回起動時にDB作成・マイグレーション・サンプルデータ投入まで自動で行う。
ポートを変える場合は `WEB_PORT=8080 docker compose up`。

## AIアシスタント

`/assistant` で、自然文の指示からタスクの検索・作成・更新を行う（Claude API を使用）。
使うにはプロジェクト直下に `.env` を作り、APIキーを設定してから起動し直す。

```sh
echo "ANTHROPIC_API_KEY=sk-ant-..." > .env
docker compose up -d
```

## よく使うコマンド

```sh
docker compose exec web bin/rails test       # テスト（初回のみ先に bin/rails db:test:prepare）
docker compose exec web bin/rails console    # コンソール
docker compose exec web bin/rubocop          # Lint
docker compose build                         # Gemfile を変更したあと
docker compose down -v                       # DBのデータごと削除
```
