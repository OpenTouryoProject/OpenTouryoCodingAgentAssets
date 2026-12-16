# Anthropic の公式のスキル（anthropics/skills）と、スキルの規格（Agent Skills）

| 項目 | 内容 |
|---|---|
| 見た日 | 2026-12-16 |
| 見た版 | https://github.com/anthropics/skills の main（66 コミット。ハッシュは控えていない）、https://agentskills.io/specification（版・日付の記載なし）、`skills/skill-creator/SKILL.md` |
| 判断 | **形式は準拠を確かめた（直すものは無い）。skill-creator の評価の仕組みは保留** |

## 規格（agentskills.io）とこちらの突き合わせ

| 規格 | 内容 | こちら（2026-12-16） |
|---|---|---|
| `name`（必須） | 1〜64 字。小文字・数字・ハイフン。先頭・末尾のハイフンと `--` は不可。**親のディレクトリ名と一致** | 48 個とも一致（`docs/authoring.md` の決まり） |
| `description`（必須） | 1〜1024 字。何をするかと、いつ使うか。照合に効く語を入れる | 最長 1020 字 |
| `license`・`metadata`（任意） | `metadata` は文字列から文字列への対応 | 48 個のうち 46 個が持つ（任意なので可） |
| `compatibility`（任意） | 1〜500 字。環境の要件があるときだけ | 使っていない |
| `allowed-tools`（任意・実験的） | 空白区切り。製品ごとに扱いが違う | 使っていない |
| フォルダ | `scripts/`・`references/`・`assets/`。参照は SKILL.md から **1 段まで** | `references/`・`samples/`・`examples.md` |
| 本文の量 | 読み込み時の本文は **5000 トークン未満を推奨**。SKILL.md は 500 行未満 | 目安 ~5000 トークン（このリポジトリの `AGENTS.md`）。規格の推奨と同じ値 |
| 検査 | `skills-ref validate ./my-skill` | 使っていない |

- **README の書き方は規格より緩い**（`name` は「小文字、空白はハイフン」とだけ書く）。こちらは規格の方に合わせる
- 対応する製品は、規格のページには書かれていない。README は Claude Code（`/plugin marketplace add anthropics/skills`）・Claude.ai・Claude API を挙げる
- Claude Code の文書によれば、**Claude Code の外（claude.ai へのアップロード・Skills API）では、前書きは `name`・`description`・`license`・`compatibility`・`metadata`・`allowed-tools` だけが許され、ほかの項目は誤りになる**。こちらは 4 項目だけなので、そのまま持ち出せる（[claude-code.md](claude-code.md)）

## skill-creator（スキルを作り・測る公式のスキル）

- 手順：書く → 現実的なお題を 2〜3 個 → スキルあり・なしで流す → 採点 → 見比べて直す、を繰り返す
- **description は呼び出されるかを決める唯一の仕組み**。「いつ使うか」は本文でなく description に書く。呼ばれにくいので、押しの強い書き方を勧める
- 単純な 1 手の依頼では、description が合っていても呼ばれないことがある
- 命令形で書き、MUST・ALWAYS を重ねるより理由を書く
- 評価：`evals/evals.json` にお題を置き、採点役が `grading.json` を書き、`benchmark.json`（通過率・時間・トークンの平均と標準偏差）に集計する
- description の最適化：呼ぶべき・呼ぶべきでないお題を約 10 個ずつ作り、学習 60・試験 40 に分け、各 3 回流して試験の点で選ぶ。`claude -p` を使うので Claude Code でだけ動く

## 判断

- **形式：** 規格に合っている。直すものは無い
- **skill-creator の評価の仕組み：保留。** ECC の `skill-comply`（[ecc.md](ecc.md)）と同じ発想で、公式なので乗りやすい。
  ただ、こちらのスキルの効きは、実地（VerifyCaTddForOT）で人が確かめていて、困っていない。description の呼ばれやすさを測る場面が出たら、これを使う
- **書き方の指針の違い：** skill-creator は「理由を書き、強い言い切りを重ねない」。こちらは「利用側に判断させない（prescriptive）」。両立はする（決まりは言い切り、理由も添える）ので、方針は変えない

## 見直す条件

- 規格の版・必須項目・上限が変わった
- スキルが呼ばれない・呼ばれすぎる、という報告が実地から出た（→ description の最適化を試す）
- スキルを claude.ai や API にも配ることにした（→ 前書きの許される項目を見直す）
