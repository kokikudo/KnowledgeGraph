# Swift プロジェクトのナレッジグラフ化 — 今後のTODO

ndjson 出力までは完了。**意味検索の実現を最優先**として、最短経路で進める。

---

## 全体フロー

```
[完了] Swift AST解析 → ノード・エッジ → ndjson/json 出力
   ↓
[STEP 1] メソッド以外の宣言種別（class/struct/protocol/enum/var）のパース確認
   ↓
[STEP 2] 各宣言に自動でコメントを追記するスキルを作成
         ↑ graph-business テキストが embedding の材料になる
   ↓
[STEP 3] Embedding生成 → output.json に埋め込んで保存
   ↓
[STEP 4] 意味検索スクリプトの実装（json全件 + コサイン類似度）
         ↑ ここで意味検索が使えるようになる ★
   ↓
--- 以下は意味検索が動いてから ---
[STEP 5] SQLite + sqlite-vec 移行（件数が増えて遅くなったら）
   ↓
[STEP 6] MCPサーバー実装
   ↓
[STEP 7] Claude Code / Cursor から自動検索
   ↓
[STEP 8] SwiftLintでコメントを強制
```

---

## 完了済み: Swift AST解析 → ndjson/json 出力

`WeatherPackage/Sources/GraphAnalyzer/` に実装済み。

| ファイル | 役割 |
|---|---|
| `ExtractNodes.swift` | SwiftSyntax で AST を歩き `/// - graph-*:` タグを抽出 |
| `Types.swift` | `NodeRecord` / `EdgeRecord` / `GraphAnnotation` 等のデータ型 |
| `Emitter.swift` | レコード群を NDJSON・JSON 文字列に変換 |
| `main.swift` | CLI エントリポイント。ファイル or ディレクトリを受け取り出力 |

対応済み宣言種別: `class`, `struct`, `protocol`, `enum`, `typealias`, `var/let`, `func`

タグ構文例:

```swift
/// - graph-stack: DataLayer
/// - graph-node: Repository
/// - graph-domain: Favorite
/// - graph-business: ユーザーのお気に入りをCore Dataから取得する
/// - graph-connects: FavoriteEntity [reads_from, via:userId] ローカルキャッシュ取得
func fetchFavorites(userId: String) async throws -> [Favorite] { ... }
```

---

## STEP 1: メソッド以外の宣言種別のパース確認

### 目的
`ExtractNodes.swift` は class/struct/protocol/enum/typealias/var にも `visit()` を実装しているが、
実際に `/// - graph-*:` タグを付けてパースが正しく動くかは未検証。STEP 2 の自動コメント追記前に確認しておく。

### 確認タスク

- [ ] テスト用 Swift ファイル（WeatherPackage 内の既存コード）に各宣言種別のタグを手書きで追加
  - `class` または `struct` に `/// - graph-stack:` `/// - graph-business:` を付与
  - `protocol` に同様のタグを付与
  - `enum` に同様のタグを付与
  - `var/let` プロパティに同様のタグを付与
- [ ] GraphAnalyzer を実行して output.json を確認
  - 各宣言が `NodeRecord` として出力されているか
  - `startLine` / `endLine` が正しいか
  - `isExported` が `public`/`open` のみ `true` になっているか
  - `parentTypeName` が反映されてメソッド名が `TypeName.methodName` 形式になっているか
- [ ] エッジ (`graph-connects`) が型宣言からも正しく出力されるか確認

### 完了条件

- WeatherApp の class/struct/protocol/enum/var すべてで NodeRecord が出力される
- タグなし宣言がノードに含まれていないことを確認

---

## STEP 2: 各宣言に自動でコメントを追記するスキルを作成

### 目的
Swift ファイルを渡すと `/// - graph-*:` コメントを自動補完する。
`graph-business` テキストが STEP 3 の embedding 材料になるため、このステップが意味検索の質を決める。

### 実装タスク

- [ ] タグなし宣言を抽出する GraphAnalyzer オプション追加 (`--unannotated`)
- [ ] Claude API 呼び出しスクリプトの実装 (Node.js or Swift)
  - プロンプト: 宣言コード + 既存ノードの domain/stack 一覧を文脈として渡す
  - 出力フォーマット: `/// - graph-stack: X\n/// - graph-business: Y\n` のみ返す
- [ ] ファイル書き換えロジック (宣言の直前に挿入)
- [ ] ドライランモード (`--dry-run` で変更プレビューのみ)

### 完了条件

- タグなし関数を含む Swift ファイルを渡すと、ドライランで提案コメントが表示される
- `--apply` で実際にファイルが書き換わる
- 既存タグがある宣言はスキップされる

---

## STEP 3: Embedding生成 → json に埋め込んで保存

### 目的
`graph-business` テキストを数値ベクトルに変換し、output.json に追記する。
SQLite は不要。json ファイルがそのままベクトルストレージになる。

### 実装タスク

- [ ] Embedding APIクライアントの実装 (Node.js スクリプト推奨)
  - 推奨: OpenAI `text-embedding-3-small` ($0.02/1Mトークン)
  - 入力: output.json の各ノードの `business` フィールド
- [ ] 差分検知ロジック
  - 前回実行時のハッシュと比較して変更ノードのみ API 送信
- [ ] output.json に `embedding` フィールドを追記して上書き保存

### 出力フォーマット（output.json のノード）

```json
{
  "kind": "node",
  "id": "Sources/Favorite/FavoriteRepository.swift:fetchFavorites",
  "business": "ユーザーのお気に入りをCore Dataから取得する",
  "embedding": [0.013, -0.421, 0.882, "...1536次元"],
  "embeddingModel": "text-embedding-3-small"
}
```

### 完了条件

- output.json の全ノードに `embedding` 配列が付与されている
- 2回目以降の実行で変更のないノードはAPI呼び出しがスキップされる

---

## STEP 4: 意味検索スクリプトの実装 ★ 意味検索ここで使える

### 目的
自然言語クエリを embedding 化し、output.json の全ノードとコサイン類似度を計算して上位N件を返す。
SQLite 不要。数百〜数千ノード規模なら全件ループで十分高速。

### 実装タスク

- [ ] 検索スクリプトの実装 (`search.ts` or `search.swift`)
  - 入力: 自然言語クエリ文字列
  - 処理: クエリを embedding 化 → output.json の全ノードとコサイン類似度を計算
  - 出力: 類似度上位N件のノード (id, business, score)
- [ ] コサイン類似度計算の実装
  ```ts
  const cosine = (a: number[], b: number[]) =>
    a.reduce((sum, v, i) => sum + v * b[i], 0) /
    (Math.sqrt(a.reduce((s, v) => s + v * v, 0)) *
     Math.sqrt(b.reduce((s, v) => s + v * v, 0)));
  ```
- [ ] エッジを辿って関連ノードも返す基本的なトラバーサル

### 使い方イメージ

```sh
swift run search "お気に入りをCore Dataから取得"
# → Sources/Favorite/FavoriteRepository.swift:fetchFavorites  score=0.94
# → Sources/Favorite/FavoriteEntity.swift:FavoriteEntity      score=0.87
```

### 完了条件

- 自然言語クエリで関連ノードが返ってくる
- Claude Code に output.json を渡して「このグラフから〇〇を探して」が機能する

---

## STEP 5: SQLite + sqlite-vec 移行（オプション・後回し可）

### 目的
ノード数が増えて全件ループが遅くなったタイミングで移行する。

### 目安
- 〜5,000ノード: json 全件ループで問題なし
- 5,000〜: SQLite + sqlite-vec を検討

### 実装タスク（必要になったら）

- [ ] スキーマ設計
  - `nodes` テーブル: id, kind, stack, domain, business, updated_at
  - `edges` テーブル: from_id, to_id, edge_type, via, description
  - `node_vectors` 仮想テーブル: sqlite-vec の `vec0`
- [ ] ndjson → DB 投入パイプライン
- [ ] UPSERT処理
- [ ] `vec_distance_cosine()` を使った類似検索クエリ

---

## STEP 6: MCPサーバー実装（オプション・後回し可）

### 目的
毎回ファイルを渡す運用が面倒になったタイミングで導入する。

### 実装タスク

- [ ] MCPサーバーの基本実装 (stdio transport)
- [ ] ツール設計

| ツール名 | 入力 | 出力 |
|---|---|---|
| `search_nodes` | クエリ文字列、件数N | 類似度上位Nノード |
| `get_node_detail` | ノードID | ノードの全情報 + エッジ |
| `traverse_graph` | 起点ノードID、深さ | 関連ノード群 |

---

## STEP 7: Claude Code / Cursor から自動検索

### Claude Codeへの接続

`.mcp.json` に追加:

```json
{
  "mcpServers": {
    "swift-product-graph": {
      "command": "/path/to/graph-mcp-server",
      "args": []
    }
  }
}
```

### 動作確認のチェックリスト

- [ ] `/mcp` でサーバーが認識されているか確認
- [ ] 自然言語クエリで適切なノードが返るか
- [ ] グラフトラバーサルで関連コードまで辿れるか

---

## STEP 8: SwiftLintでコメントを強制（オプション）

- [ ] SwiftLint カスタムルール: `public`/`open` な宣言に `graph-business` タグが必須
- [ ] CI (GitHub Actions) に組み込み、未タグ宣言があればPRをブロック

---

## マイルストーン目安

| マイルストーン | 内容 | 所要時間目安 |
|---|---|---|
| ✅ M0 | AST解析 + ndjson/json出力 | 完了 |
| M1 | STEP 1完了 (パース確認) | 半日 |
| M2 | STEP 2完了 (自動コメントスキル) | 1〜2日 |
| M3 | STEP 3完了 (Embedding生成) | 1日 |
| **M4** | **STEP 4完了 (意味検索) ← 最初のゴール** | **1日** |
| M5 | STEP 5完了 (SQLite移行・任意) | 2〜3日 |
| M6 | STEP 6完了 (MCPサーバー・任意) | 2〜3日 |
| M7 | STEP 7完了 (Claude Code接続・任意) | 1日 |

---

## 注意点・ハマりどころ

- **Embedding次元の固定**: 一度決めたモデル/次元を変更すると全ノードの再生成が必要。最初に決めて統一する。
- **ノードIDの安定性**: ファイルリネームや関数名変更でIDが変わるとembeddingが無駄になる。リネーム検知は将来課題。
- **APIキーの管理**: OpenAIのキーは `.env` または環境変数で管理。リポジトリにコミットしない。
- **コードの機密性**: 業務コードを外部APIに送る前に社内ルールを確認。機密性が高ければローカルEmbedding一択。
- **graph-connects の targetId**: 現状は文字列だが、STEP 5 以降は `filePath:name` 形式の完全修飾 ID に統一する必要がある。
