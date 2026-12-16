# ECC（https://github.com/affaan-m/ECC）

| 項目 | 内容 |
|---|---|
| 見た日 | 2026-12-16（その日の HEAD。コミットのハッシュは控えていない） |
| 見た範囲 | スキル 328・役 72 を名前と説明で全部。うち OpenTouryo のアプリ開発・テスト先行・品質の記録・スキルの開発に関わりそうな 16 個は中身まで |
| ライセンス | MIT（文面を写すなら著作権の表示が要る） |
| 判断 | **取り込まない**（作者判断・2026-12-16） |

## どういうものか

どの言語・どのツールでも使える「エージェントの作業の進め方」そのもの（計画 → テスト → 実装 → レビュー → 検証 → 記憶 → 改善）を配る。
役 72・スキル 328・コマンド 99・フック・規約（23 言語）・記憶・継続学習・AgentShield（エージェントの設定を攻撃面として調べる）。Claude Code・Codex・Cursor・Copilot・Gemini など十数種に対応。

当リポジトリは逆に、**OpenTouryo という 1 つのフレームワークで正しく書くための、実ソースで裏を取った知識**と、品質の記録の仕組みを配る。狙いがほぼ重ならない。

## 取り込まない理由

1. **汎用と言いながら、.NET はモダン .NET の 1 つの構成に決め打っている。**
   C# の部品（`dotnet-patterns`・`csharp-testing`・`csharp-reviewer`・`rules/csharp/*`）は、ASP.NET Core・record・DI・EF Core の Repository・Minimal API・xUnit・NSubstitute・Testcontainers が前提。
   OpenTouryo（net48 と net10.0、WebForms・WinForms・MVC、Dam・自動生成の DAO、基底クラスの改造、NUnit）とぶつかる。
   規約（`rules/`）は常に読み込まれる種類なので、スキルより強く効く。**OpenTouryo のリポジトリに ECC を入れるなら、`rules/csharp` と `dotnet-patterns`・`csharp-testing` は外す必要がある。**
   作者の評：ドメイン（業務・既存の資産）によって技術を選ぶ作りなら、なかなか良い。
2. **広く浅い。** どこでも通る良い書き方の集まりで、当リポジトリの価値（例：MessageBox が主窓の子孫に出る、`StateServer` なら `aspnet_state` が要る、Dam の使い分け）は載りようがない。
3. **作業中のフックと自動の記憶が中心で、当リポジトリの方針と合わない。**
   `gateguard`・`delivery-gate`・`hooks.json`・継続学習は、Claude Code の操作に掛けるフックで止める・記憶する作り。
   当リポジトリは、確認の画面で何の変更か分からず人が機械的に許していたので、PreToolUse のフック（段 1）を 2026-12-15 にやめた（dc7b1f3）。記録は git の commit-msg（段 2）と CI（段 3）のトレーラーで残す。
4. **品質の記録は当リポジトリの方が進んでいる。** テストを消して通すことへの対策が、ECC ではチェックリストの 1 行、当リポジトリでは期待値の変更の検出器とトレーラー（`Expectation-Change`・`Found-By`・`Tested-with`・`Reviewed-with`）として動いている。
   `tdd-workflow` も例が Jest 中心でカバレッジ 80% が一律。`TESTING.md` と実装役・レビュー役の方が具体的。

## 候補に挙げたが、見送ったもの

どれも「OpenTouryo の言葉で書き直す」前提の候補だった。作者は魅力が乏しいと判断した。

| ECC | 借りられそうだったもの | 入れる先の案 |
|---|---|---|
| `skill-comply` | スキルが守られているかを、促し方を 3 段階に変えたお題を `claude -p` で流し、ツールの呼び出しの順で測る | 当リポジトリの開発の道具（配らない）。**ECC にしか無い発想はこれだけ** |
| `loop-design-check` | エージェントを繰り返し回す仕組みの 5 つの失敗の型（「全テストが通る」だけを終わりの条件にするとテストを消す、など） | `src/docs/plan/cmn-testfirst.md` の見直しの物差し（検出器と判断の代行で、対策はおおむね持っている） |
| `test-collaboration` | 要求・業務規則・リスクとテストの ID を結ぶ台帳 | `TESTING.md`・テスト先行の見本 |
| `click-path-audit` | ボタンの文言どおりの最終状態になるかを、共有の状態の副作用で追う | テスト先行の観点（ViewState・Session・画面の遷移） |
| `inherit-legacy-style` | 既存の資産の暗黙の規約を抜き出し、食い違いを 1 つずつ人に選ばせる | `project-transform`・`project-policy` |
| `windows-desktop-e2e` | 失敗したときの画面の写し、揺れの再現のときだけの手順ごとの記録、Job Object での子プロセスの取り残しの防止 | `test-e2e-desktop` の references（ECC 側は pywinauto で、FlaUI の実測の当リポジトリの方が詳しい） |
| `silent-failure-hunter`・`pr-test-analyzer` | 例外の握りつぶし・失敗を隠す既定値、変えた振る舞いにテストが届いているか | `opentouryo-change-reviewer`・`test-reviewer` の観点 |

ほかに、配り方の参考として、プラグイン形式（`/plugin`）での配布とアンインストールを挙げた。手を入れたファイルを上書きしない導入の仕組みは、両者がほぼ同じ形に行き着いている。

## 見直す条件

- ECC が、ドメインや既存の資産から技術を選ぶ作りになった（.NET の規約が 1 つの構成への決め打ちでなくなった）
- スキルが守られているかを、実地（VerifyCaTddForOT）で人が確かめるのが追いつかなくなった（→ `skill-comply` の発想を見直す）
- 当リポジトリを Claude Code のプラグインとして配ることを決めた（→ 配り方・アンインストールを見直す）
