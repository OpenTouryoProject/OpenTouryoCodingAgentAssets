# Claude Code（スキル・役の定義・CLAUDE.md・プラグインの仕様）

| 項目 | 内容 |
|---|---|
| 見た日 | 2026-12-16 |
| 見た版 | 手元の Claude Code 2.1.348。変更履歴（https://github.com/anthropics/claude-code の CHANGELOG.md。2.1.348〜およそ 2.1.330 を読んだ。それより古い版は読んでいない）。文書は https://code.claude.com/docs/en/ の skills・sub-agents・memory・plugins（更新日の記載なし） |
| 判断 | **配り方の前提はおおむね合っている。HTML コメントの前提だけが、スキルについて誤っていた（下記。2026-12-16 に直した）。プラグインでの配布は保留** |

## 実地で確かめたこと（2026-12-16・2.1.348）

**HTML コメント `<!-- -->` は、`CLAUDE.md` とその @ で読み込むファイルでは消えるが、スキル（SKILL.md）では消えない。**

- スキル：使い捨てのフォルダにスキルを置き、`claude -p`（sonnet）で Skill の道具から読ませた。**ブロックの形・行の中の形とも、コメントの中の文字列がそのまま渡った**
- `CLAUDE.md` の @：このリポジトリの `AGENTS.md`（`CLAUDE.md` の `@AGENTS.md` で読まれる）の 24〜31 行目のブロックのコメントは、セッションの文脈に入っていなかった
- 文書（memory）は「`CLAUDE.md` のブロックの形の HTML コメントは、文脈に入れる前に除く。コード ブロックの中は残す」とだけ書く。スキルの文書は HTML コメントに触れていない
- このリポジトリの `AGENTS.md`「スキルの標準準拠」は「HTML コメントは読み込み時に除去される」とし、スキルのトークンもコメントを除いて数えている。**スキルについては実際より少なく数えていた**：
  48 個のコメントの合計は約 2,081 トークン。コメント込みで 5,000 を超えるのは `opentouryo-auth`（5,319）・`opentouryo-base2-customize`（5,169）・`opentouryo-layer-p-mvc`（5,165）
- 役の定義（`.claude/agents/`）のコメントは各 10 トークンほどで、確かめていない
- 配布物の `AGENTS.md` のコメント（約 1,156 トークン）は、Claude Code では `CLAUDE.md` の @ 経由なので消える。**Copilot など、ほかの製品で消えるかは確かめていない**

## 文書・変更履歴から、こちらに関わること

| 項目 | 内容 | こちら |
|---|---|---|
| スキルの前書き | `name`・`description`・`when_to_use`・`argument-hint`・`arguments`・`disable-model-invocation`・`user-invocable`・`allowed-tools`・`disallowed-tools`・`model`・`effort`・`context`・`agent`・`background`・`hooks`・`paths`・`shell`・`metadata`・`license`・`compatibility`。知らない項目は黙って無視 | 4 項目だけ。合っている |
| description の上限 | 一覧では `description` と `when_to_use` の合計を 1,536 字で切る。一覧の予算は文脈の 1% | 最長 1020 字。合っている |
| SKILL.md の量 | 字数・トークンの上限は無い。「500 行未満に」の助言。要約の後は 1 スキル 5,000 トークン・合計 25,000 まで残す | 目安 ~5000 トークン。合っている |
| 前書きの CRLF | 2.1.333 で直った：CRLF のファイルで、前書きに引用符の無い「:」や glob があると、前書きが無視されていた | 当たらない（原本も導入先も LF。`description` に引用符の無い「:」も無い） |
| 前書きの大きさ | 2.1.340：前書きが 64 KB を超えるスキル・役は読み込まない | 当たらない |
| 役の定義 | `name`（256 字まで。`:` 不可）と `description` が必須。無いと黙って読み飛ばす。`model` は `sonnet`・`opus`・`haiku`・`fable`・モデル ID・`inherit`。省くと会話のモデルを継ぐ。項目名は camelCase | 3 個とも `name`・`description`・`model` を持つ。合っている |
| CLAUDE.md の @ | 取り込むファイルからの相対パス。深さは 4 まで。Windows でも `/` で書く（`\` だと読まれない）。**取り込んでも文脈の量は減らない** | 生成する `CLAUDE.md` は `@AGENTS.md`・`@QUALITY.common.md`・`@QUALITY.md`。毎回は要らない手順を @ で読まない `QUALITY.procedures.md` へ分けた（2026-12-16）のは、この仕様に合う |
| CLAUDE.md の量 | 「1 ファイル 200 行未満を目安に」 | 生成する `CLAUDE.md` は数行。取り込む `AGENTS.md` は約 290 行・約 4,545 トークン（目安はトークンで測る） |
| AGENTS.md | 2.1.277 から、`CLAUDE.md` が無いときだけ `AGENTS.md` を直接読む。複数の製品で共有するなら `CLAUDE.md` に `@AGENTS.md` を書くのが文書の勧め | 生成する `CLAUDE.md` はその形 |
| MEMORY.md | 2.1.348：自動の記憶の `MEMORY.md` は、厳密に従う指示としては渡さなくなった。厳しい決まりは `CLAUDE.md` に | 配布物は記憶に頼っていない |
| プラグイン | `.claude-plugin/plugin.json` と `skills/<名前>/SKILL.md`・`agents/*.md`・`hooks/hooks.json`・`.mcp.json`。マーケットプレイスは `.claude-plugin/marketplace.json`。スキルは `/プラグイン名:スキル名` になる。**プラグインの役の定義は `hooks`・`mcpServers`・`permissionMode` を無視**。範囲は利用者・プロジェクト・手元 | 使っていない（`install.ps1` で写す） |
| フック | 新しい出来事（`PreSkillShellCommand`・`Interrupt`）、auto モードの扱いの変更 | 段 1 の PreToolUse は使わない（2026-12-15） |

## 判断

- **HTML コメント：** スキルの執筆者メモは文脈に入る。**作者判断（2026-12-16）で、メモはスキルに残し、トークンはコメント込みで測ることにした。**
  このリポジトリの `AGENTS.md`・`docs/authoring.md`・`DevelopmentHistory.md` 2.6・3 節の前提を直し、込みで 5,000 を超えた 3 個を
  auth 4,954・base2-customize 4,993・layer-p-mvc 4,998 に縮めた（古くなったメモを 1 行にし、「やってはいけないこと」の重なりをまとめた）。
  スキルの中の「（Claude Code は読み込み時に除去）」の注記（project-setup-core・project-transform）も消した
- **プラグインでの配布：保留。** 目録による「手を入れたファイルを上書きしない」判定がプラグインの更新では効かないこと、導入先のリポジトリに写して版を git に残す今の形（OpenTouryo・MultiPurposeAuthSite・テンプレート）と合わないことから、今は `install.ps1` のまま
- そのほかは、今の配り方に合っている

## 見直す条件

- Claude Code の版が上がるたびに、変更履歴の「skills」「agents」「CLAUDE.md」「plugin」を拾う（見た所まで：2.1.348）
- スキルの HTML コメントの扱いが文書に書かれた、または変わった（→ 上の実地の確かめを繰り返す。手順：使い捨てのフォルダにコメント入りのスキルを置き、`claude -p` で読ませて、コメントの中の文字列が渡るかを見る）
- 導入先が、写すより更新の楽なプラグインを望んだ
