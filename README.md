# 今夜なに食べる？

共働きの3人家族（父・母・子供）の、今夜の晩ごはんを決めるためのWebアプリ。
気分や食べたいものの質問に答えると、AI（Claude）が20分以内でかんたんに作れる候補を出し、
気に入ったものはお気に入りに保存、決めたものは履歴に残る。
バックエンドは Rails 8（JSON API）+ PostgreSQL、フロントエンドは Next.js（React）。
開発環境は Docker Compose で動かす。

| サービス | 中身 | URL |
|---|---|---|
| `frontend` | Next.js（`frontend/`） | http://localhost:3001 |
| `backend` | Rails API（リポジトリ直下） | http://localhost:3002/api/dishes |
| `db` | PostgreSQL 17 | — |

ブラウザが開くのは Next.js だけ。Next.js がサーバー側（Server Components / Server Actions）から
Docker 内のホスト名 `http://backend:3000` で Rails API を呼ぶ。そのためブラウザから Rails へ直接の通信は発生せず、CORS の設定もない。

## 画面

| パス | 内容 |
|---|---|
| `/` | 今夜の晩ごはん。決まっていれば表示。質問（気分・メイン・ジャンル・スタイル・食べたいもの）に答えるとAIが候補を出し、「今夜はこれにする」「お気に入りに保存」ができる |
| `/favorites` | お気に入りの一覧・追加・編集・削除。「おまかせで選ぶ」でランダムに1つ選ぶ |
| `/history` | これまでの晩ごはんの記録 |

## 起動

```sh
docker compose up
```

http://localhost:3001 を開く。初回起動時にDB作成・マイグレーション・サンプルデータ投入まで自動で行う。
ポートを変える場合は `WEB_PORT=8080 API_PORT=8081 docker compose up`。

## API

| メソッド | パス | 内容 |
|---|---|---|
| POST | `/api/suggestions` | AIの提案 `{ conditions: { mood, main, genre, style, request, avoid, exclude: [] } }` → `{ suggestions }`。選択肢は `DinnerConditions` を参照（空ならおまかせ）。保存はしない |
| GET | `/api/dishes` | お気に入りの一覧 |
| GET | `/api/dishes/:id` | お気に入り1件 |
| POST | `/api/dishes` | お気に入りを追加 `{ dish: {...} }`（`ingredients` / `steps` は1行1項目の文字列か配列） |
| PATCH | `/api/dishes/:id` | お気に入りを更新 |
| DELETE | `/api/dishes/:id` | お気に入りを削除（食べた記録は残る） |
| GET | `/api/meals` | 晩ごはんの記録（新しい順）と今日の日付 `{ meals, today }` |
| POST | `/api/meals` | その日の晩ごはんを決める `{ meal: { name, dish_id, eaten_on } }`。1日1件で、決まっていれば置き換える。`eaten_on` 省略時は今日 |
| DELETE | `/api/meals/:id` | 記録を削除 |

バリデーションエラーは `422 { errors: [...] }`、それ以外のエラーは `{ error: "..." }` で返す。

## AIの提案

`app/agents/dinner_suggester.rb`。質問への答えに加えて、最近14日の晩ごはんとお気に入り（20分以内のもの）をClaudeに渡し、
献立が続かないように候補を3つ作らせる（構造化出力）。家族構成（大人2・子供1）、調理時間（20分以内）、
かんたんさ（4手順以内・市販品OK・子供も食べやすい味）は固定の前提としてプロンプトに書いている。使うにはプロジェクト直下に `.env` を作り、APIキーを設定してから起動し直す。

```sh
echo "ANTHROPIC_API_KEY=sk-ant-..." > .env
docker compose up -d
```

## CI

GitHub Actions（`.github/workflows/ci.yml`）で、PRとmainへのpushのたびに次を並べて実行する。

| ジョブ | 内容 |
|---|---|
| Backend: Lint・セキュリティ | RuboCop、bundler-audit（gemの脆弱性）、Brakeman（コードのセキュリティ） |
| Backend: テスト | PostgreSQLを立てて `bin/rails test` と seeds の投入 |
| Frontend: Lint・型チェック・ビルド | ESLint、`tsc --noEmit`、`next build` |

## デプロイ（CD）

| 対象 | デプロイ先 | タイミング |
|---|---|---|
| 画面（Next.js） | Vercel | mainにpushされたら本番へ。PRごとにプレビューURLも作られる |
| API（Rails）・DB | Render（`render.yaml`） | mainにpushされ、CIが通ったら本番へ |

本番では公開URLになるため、次の2つで守っている（どちらも環境変数が未設定なら無効で、開発環境には影響しない）。

- **ベーシック認証**（`frontend/proxy.ts`）: `BASIC_AUTH_USER` / `BASIC_AUTH_PASSWORD` を設定すると、画面を開くのにIDとパスワードが必要になる
- **APIトークン**（`ApplicationController`）: Rails に `API_TOKEN` を設定すると、同じ値を `Authorization: Bearer` で送る呼び出し元（Vercel上のNext.js）しか受け付けない

### 初回のセットアップ

1. **Render**（API・DB）
   1. Render の Dashboard で「New → Blueprint」を選び、このリポジトリを選ぶ
   2. `ANTHROPIC_API_KEY` を聞かれるので入力して作成する
   3. 作成された `dinner-picker-api` の URL（例: `https://dinner-picker-api.onrender.com`）と、Environment にある `API_TOKEN` の値を控える
2. **Vercel**（画面）
   1. Vercel で「Add New → Project」を選び、このリポジトリを Import する
   2. Root Directory を `frontend` にする
   3. Environment Variables に次を設定して Deploy する

      | 名前 | 値 |
      |---|---|
      | `API_URL` | Render の URL |
      | `API_TOKEN` | Render の `API_TOKEN` と同じ値 |
      | `BASIC_AUTH_USER` | 画面に入るときのID（家族で共有） |
      | `BASIC_AUTH_PASSWORD` | 画面に入るときのパスワード（長めのものにする） |

### 注意

- Render の無料プランは、15分アクセスがないとスリープする。次に開くときは表示まで1分ほどかかる
- Render の無料プランのDBは、作成から30日で期限が切れる。続けて使うなら有料プランに変える
- 本番のDBは空から始まる（サンプルデータは本番では入れない）
- Vercel のプレビューにも上の環境変数を設定すると、プレビューも本番のAPI・DBを使う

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
