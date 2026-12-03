# Task Manager

タスク管理アプリ。バックエンドは Rails 8（JSON API）+ PostgreSQL、フロントエンドは Next.js（React）。
開発環境は Docker Compose で動かす。

| サービス | 中身 | URL |
|---|---|---|
| `frontend` | Next.js（`frontend/`） | http://localhost:3001 |
| `backend` | Rails API（リポジトリ直下） | http://localhost:3002/api/tasks |
| `db` | PostgreSQL 17 | — |

ブラウザが開くのは Next.js だけ。Next.js がサーバー側（Server Components / Server Actions）から
Docker 内のホスト名 `http://backend:3000` で Rails API を呼ぶ。そのためブラウザから Rails へ直接の通信は発生せず、CORS の設定もない。

## 起動

```sh
docker compose up
```

http://localhost:3001 を開く。初回起動時にDB作成・マイグレーション・サンプルデータ投入まで自動で行う。
ポートを変える場合は `WEB_PORT=8080 API_PORT=8081 docker compose up`。

## API

| メソッド | パス | 内容 |
|---|---|---|
| GET | `/api/tasks?q=&status=&sort=` | 一覧とステータスごとの件数 `{ tasks, counts }` |
| GET | `/api/tasks/:id` | 1件 |
| POST | `/api/tasks` | 作成 `{ task: {...} }` |
| PATCH | `/api/tasks/:id` | 更新 `{ task: {...} }` |
| DELETE | `/api/tasks/:id` | 削除 |
| POST | `/api/bulk_tasks` | まとめて作成 `{ bulk_task: { titles, priority, due_on } }` |
| POST | `/api/assistant` | AIアシスタント `{ prompt }` → `{ text, actions }` |

バリデーションエラーは `422 { errors: [...] }`、それ以外のエラーは `{ error: "..." }` で返す。

## AIアシスタント

`/assistant` で、自然文の指示からタスクの検索・作成・更新を行う（Claude API を使用）。
使うにはプロジェクト直下に `.env` を作り、APIキーを設定してから起動し直す。

```sh
echo "ANTHROPIC_API_KEY=sk-ant-..." > .env
docker compose up -d
```

## よく使うコマンド

```sh
# バックエンド
docker compose exec backend bin/rails test       # テスト（初回のみ先に bin/rails db:test:prepare）
docker compose exec backend bin/rails console    # コンソール
docker compose exec backend bin/rubocop          # Lint

# フロントエンド
docker compose exec frontend npm run lint        # Lint
docker compose exec frontend npx tsc --noEmit    # 型チェック

docker compose build                             # Gemfile / package.json を変更したあと
docker compose down -v                           # DBのデータごと削除
```

`frontend/package.json` を変更したら、`docker compose build frontend` に加えて
`docker compose down -v` か `docker volume rm cafe_frontend_node_modules` で node_modules のボリュームを作り直す。
