# graph-jsdoc-extractor

TypeScript コードベースを走査し、`@graph-*` JSDoc アノテーションを抽出して、グラフデータベースにロードできる NDJSON を出力する**サンプル**ライブラリです。

> ⚠️ これはメンテナンスされているライブラリではなく、**サンプルリポジトリ**です。
> 自由にフォーク・コピーして、独自パイプラインのリファレンスとして活用してください。
> Issue や PR は可能な範囲で対応しますが、このリポジトリの目的はアプローチを再現可能にすることであり、長期的な依存対象になることではありません。

## なぜ作ったのか

このアイデアは（リンク先のブログシリーズで詳しく解説しています）**ビジネスコンテキストをソースコード自体に**少数の JSDoc タグとして埋め込み、そこから直接ナレッジグラフを構築するというものです。アノテーションは同時に2つの役割を果たします。

1. コードを読む人間向けに各宣言をドキュメント化する。
2. AI エージェント（レビューボット・インシデント対応エージェント・コードベース Q&A など）がセマンティック検索できる**グラフの唯一の信頼できる情報源**となる。

このリポジトリには**抽出ステップのみ**が含まれています。「コードを走査し、タグを解析し、グラフ DB が取り込めるものを出力する」という地味なパートです。その後のステップ（埋め込み生成・セマンティック検索・MCP 統合・スタックをまたいだ名前解決）は意図的に含めていません。プロジェクトごとに異なるアプローチが必要だからです。

## アノテーションの形式

5つのタグはすべて任意ですが、ノードになるには少なくとも1つが必要です。5番目の `@graph-connects` は繰り返し使用できます。

| タグ | 意味 |
|---|---|
| `@graph-node <NodeType>` | デフォルトの "Function" ノードタイプを上書き。自由な文字列。 |
| `@graph-stack <name>` | 宣言が属する論理スタック/サービス。 |
| `@graph-domain A, B` | カンマ区切りのビジネスドメイン。複数のドメインに属することができる。 |
| `@graph-business <text>` | 宣言が何をするかの説明。グラフをセマンティック検索可能にする中核情報。 |
| `@graph-connects <target> [<rel>[, <opt>]*] <description>` | 1つの出方向エッジ。複数ある場合は繰り返す。`@graph-connects none` で「確認済み、出方向エッジなし」を明示できる。 |

`@graph-connects` の構文:

```text
@graph-connects users [reads_from] read a user by id
@graph-connects users [reads_from, via:id] read a user by id
@graph-connects users [reads_from, 1:N, via:createdAt] paginate users
@graph-connects none
```

- `target` — この宣言が触れる対象の名前（他の関数・テーブル・トピックなど）。生の文字列であり、正規ノード ID への解決はダウンストリームのパイプラインが行う。
- `relationship` — 角括弧内の最初の項目。代表的な値: `calls`, `reads_from`, `writes_to`, `publishes`, `triggers`, `queries`。
- `via:<field>` — オプション。アクセスに使うフィールド/キー（例: `WHERE id = ?` なら `via:id`）。
- `cardinality` — オプション。自由形式（例: `1:1`, `1:N`, `N:M`）。

## クイックスタート

```bash
# クローン & インストール
git clone https://github.com/thujikun/graph-jsdoc-extractor.git
cd graph-jsdoc-extractor
pnpm install   # または: npm install

# 付属サンプルを実行（examples/sample を解析し、NDJSON を stdout に出力）
pnpm run example
```

リポジトリをクローンしなくても形式を確認できるよう、サンプル出力のビルド済みコピーが
[`examples/sample/output.ndjson`](examples/sample/output.ndjson) にあります。再生成するには:

```bash
pnpm run example > examples/sample/output.ndjson
```

以下のようなレコードが出力されます:

```json
{"kind":"node","id":"src/user-service.ts:getUserById","name":"getUserById","filePath":"src/user-service.ts","startLine":...,"nodeType":"Function","stack":"user-service","domains":["Identity"],"business":"Look up a user record by their primary id.", ...}
{"kind":"edge","id":"src/user-service.ts:getUserById--reads_from[via:id]-->users","sourceId":"src/user-service.ts:getUserById","targetId":"users","edgeType":"reads_from","via":"id", ...}
```

## 自分のプロジェクトで使う

```ts
import { parseGraphTags, exportsToNDJSON } from 'graph-jsdoc-extractor';
import * as fs from 'node:fs';

const exports = await parseGraphTags(
  ['src/**/*.ts', 'apps/**/*.ts'],
  {
    cwd: process.cwd(),
    logger: console, // 省略するとサイレント
  },
);

fs.writeFileSync('graph.ndjson', exportsToNDJSON(exports));
```

出力は2種類のレコードで構成されます:

- `{ kind: "node", id, name, filePath, ... tags }`
- `{ kind: "edge", id, sourceId, targetId, edgeType, cardinality, via, description }`

`targetId` は `@graph-connects` から取得した生文字列です。ノードセットに対する解決（名前照合・修飾名照合・外部グラフマージなど）はローダー側で行う想定です。解決ルールはプロジェクト固有なので、このライブラリはあえて選択しません。

## このライブラリが**しない**こと

- `@graph-connects` のターゲットを正規ノード ID に解決する。
- 埋め込みの生成（Vertex AI・OpenAI など）。
- 特定のグラフデータベースへのロード。
- タグ値のプロジェクト許可リストへのバリデーション。
- すべての宣言にアノテーションが付いているかの強制（それはリンターで行う — 後述の「さらに発展させるには」を参照）。

これらは意図的な省略です。各プロジェクトはそれらのステップに独自の規約を持っており、含めるとライブラリが意見を持ちすぎてしまいます。

## さらに発展させるには

このコードのベースとなったブログシリーズでは以下を解説しています:

- 私たちのコードベースでのターゲット解決の実装（同スタック優先・修飾名照合などを組み合わせた多段リゾルバー）。
- `@graph-business` テキストを埋め込みに変換し、エージェントがセマンティック検索できるベクトルインデックスを構築する方法。
- ESLint プラグインですべての宣言に意味のあるタグが付いていることを強制し、コードが成長してもグラフを完全に保つ方法。
- MCP サーバーが AI エージェント向けにグラフをフロントする方法（検索・詳細・トラバース、次のアクションのヒントを含む「Runbook」付き）。

各記事へのリンクはシリーズ内にあります。このリポジトリは、抽出ステップを単独で確認し、独自のパイプラインに応用できるよう公開しています。

## ライセンス

MIT。[LICENSE](LICENSE) を参照してください。
