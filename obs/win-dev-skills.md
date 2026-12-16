# win-dev-skills（Microsoft の WinUI 3 向けのスキル）

| 項目 | 内容 |
|---|---|
| 見た日 | 2026-12-16 |
| 見た版 | プラグイン `winui` 0.6.1（https://github.com/microsoft/win-dev-skills。この開発機の Claude Code にプラグインとして入っているものの実物を読んだ） |
| ライセンス | MIT |
| 判断 | **取り込まない。ただし、UI の E2E の 3 点と、配り方の形は参考として残す** |

## どういうものか

作り手（Microsoft）が、自分の技術領域（WinUI 3・Windows App SDK・XAML）に絞ったスキル集。ECC（[ecc.md](ecc.md)）の「汎用で広く浅い」と反対の作りで、こちらの OpenTouryo 向けのアセットと同じ側にある。

- スキル 8 個：`winui-setup`・`winui-dev-workflow`・`winui-design`・`winui-code-review`・`winui-ui-testing`・`winui-packaging`・`winui-wpf-migration`・`winui-session-report`。役 1 個：`winui-dev`
- **道具と組になっている**：`winapp`（CLI。`new`・`run`・`find-ui`・`ui`・`cert`・`sign`）、同梱の Roslyn のアナライザ（`Microsoft.WindowsAppSDK.Analyzers.dll`）、`BuildAndRun.ps1`、`Analyze-Session.ps1`
- **1 つの中身を、複数の製品へ配る**：`agent-plugin/skills/` を正にし、製品ごとの定義（`.claude-plugin/plugin.json`・`.codex-plugin/plugin.json`・`agent-plugin/plugin.json`〔agent-plugins.org の schema〕・`openclaw.plugin.json`）が同じ置き場を指す。Copilot 向けの役は `com.github.copilot/agents/`
- 前書きは `name`・`description` だけ（役は `user-invocable` も）。本文は英語

## `winui-ui-testing` と、こちらの `opentouryo-test-e2e-desktop` の比較

| 観点 | winui-ui-testing | opentouryo-test-e2e-desktop |
|---|---|---|
| 道具 | `winapp ui`（UIA。CLI の動詞を PowerShell から呼ぶ） | FlaUI（UIA3）を NUnit から使う |
| テストの形 | 使い捨ての `ui-tests.ps1` を作り、1 回で流して `test-results.json` に出す。**エージェントが作ったアプリをその場で確かめる**ため | 回帰テストとしてリポジトリに残す（テスト先行・期待値の根拠・検出器の対象） |
| 対象 | どの Windows のアプリでも（Win32・WPF・WinForms・WinUI 3） | OpenTouryo の Windows Forms の画面（MessageBox が主窓の子孫に出る、DataGridView、RDP の切断・最小化など、実測の知識） |
| 値の読み方 | `wait-for --value` が型ごとに読み方を変える（TextPattern → ValuePattern → TogglePattern → SelectionPattern → Name） | 型ごとの読み方を references に実測で持つ |
| 見た目 | **UIA の合否は、切れ・重なり・配色の誤りを見ない**ので、状態ごとに画面を写して見る。見た目のチェックリストを持ち、1 つでも「いいえ」なら失敗 | 読めない所は目で見る確認に回す |
| 直しの回数 | **直して流し直すのは 2 回まで。** それでも落ちるものは既知の問題として報告し、繰り返さない | 司令役の手順（`cmn-testfirst.md`）の往復の上限（3 往復で人に上げる） |
| 永続化の確かめ | 再起動せず、データのファイルを読んで確かめる | DB を読んで確かめる |

**こちらの方が詳しい所は多い**（MessageBox・DataGridView・PrintWindow・RDP・揺れの要因の実測）。逆に借りる価値があるのは次の 3 点：

1. **UIA の合否は見た目の崩れを見ない**、を明文にした見た目のチェックリスト（切れ・`…` で切れた文字・右端の欠け・重なり・使われない余白）
2. 状態ごとに画面を写す（失敗したときだけでなく、主な操作の後ごとに）
3. `send-keys` の 2 つの送り方の違い（PostMessage は `TextChanged` は起きるが 1 文字ずつの `KeyDown` は起きない、SendInput はショートカットに要る）。WinForms でも同じ区別が効くかは、こちらで確かめていない

## `winui-session-report`

エージェントのセッション（Copilot CLI・Claude Code の記録）を読み、手数・トークン・**どのスキルをいつ読んだか**・組み立ての失敗の型・堂々巡り（組み立ての繰り返し・同じファイルの読み直し）を報告する。

- **個人の情報の扱いを先に決めている**：明示の依頼が無ければ動かない。報告の先頭に注意書きを入れ、利用者への返事でも「共有の前に読んで伏せる」を伝えさせる
- 報告から、アナライザに足す規則や道具の改善を探す、までを手順にしている
- こちらで似たことをするなら、テスト先行の実地（VerifyCaTddForOT）の振り返りで「スキルがいつ読まれたか」を数える道具になる。ECC の `skill-comply`（お題を変えて測る）・skill-creator の評価（[anthropic-skills.md](anthropic-skills.md)）と違い、**実際のセッションの記録を読む**ので、追加のトークン代が要らない

## 判断

- **取り込まない。** 対象が WinUI 3 で、OpenTouryo の画面（WebForms・WinForms・MVC）と重ならない
- **参考として残すもの：**
  - 上の UI の E2E の 3 点。`opentouryo-test-e2e-desktop` を次に直すときに、見た目のチェックリストを足すかを作者に聞く
  - `winui-session-report` の「実際のセッションの記録から、スキルが読まれたかを数える」発想。実地の振り返りで、スキルの効きを数で見たくなったら検討する
  - 1 つの中身を製品ごとの定義で指す配り方。こちらは `install.ps1` が製品ごとに変換して写す（[claude-code.md](claude-code.md) のプラグインの保留と併せて見る）
- 作り手が領域に絞ると、道具（CLI・アナライザ）と組にでき、スキルの文面が短くなる。ECC の決め打ちの問題（汎用と言いながら 1 つの構成に決める）は起きない

## 見直す条件

- win-dev-skills の版が上がった（見た所まで：0.6.1）。特に `winapp ui` の WinForms での扱い
- `opentouryo-test-e2e-desktop` を直す（→ 上の 3 点を照らす）
- 実地の振り返りで、スキルの効きを数で見る必要が出た（→ `winui-session-report` の作りを見る）
