# 期待値の変更の検出器：共通の本体と規則の切り分け（Issue #3）

このリポジトリ用の記録（導入先へは配らない）。
OpenTouryo（OpenTouryo#640）と MultiPurposeAuthSite（MultiPurposeAuthSite#315）に別々の実装で入っていた検出器を読み比べ、
**共通の本体**（`src/quality/ExpectationGuard/`。原本はこのリポジトリ）と、**リポジトリごとの規則**（導入先の `rules.psd1`）に分けた。

- 比べた版：OpenTouryo `origin/5th_agent` = `303611d5`、MultiPurposeAuthSite `origin/5th_agent` = `fed34aa8`（どちらも 2026-11-06）
- 段階 1〜3（切り分け・本体・`install.ps1 -IncludeQualityGuard`）はこのリポジトリで行った。
  段階 4（各リポジトリでの置き換え）は OpenTouryo#657・MultiPurposeAuthSite#335、段階 5（「要確認」）はその後。

## 1. 構成

```
src/quality/ExpectationGuard/          原本（install.ps1 -IncludeQualityGuard が写す）
  CheckExpectationChange.ps1           本体（段 1〜3 の判定。規則は持たない）
  rules.common.psd1                    共通の規則（写し。仕組みのファイル・コメントの行・承認のトレーラー・段 1 の書き込みの判定）
  rules.sample.psd1                    リポジトリごとの規則の見本（導入先に rules.psd1 が無いときだけ置く）
  ExpectationGuard.ps1                 段 1：PreToolUse フック（本体の -PreToolUse を呼ぶだけ）
  commit-msg                           段 2：Git フック
  expectation-change.yml               段 3：CI の雛形（無いときだけ置く。以後は導入先が持つ）
  tests/                               判定の用例（cases.psd1 ＋ Run-Tests.ps1。導入先では ExpectationGuard.Tests/）
docs/expectation-guard/                段階 4 の下書き（このリポジトリ用）
  rules.OpenTouryo.psd1                OpenTouryo の rules.psd1
  CompareGolden.OpenTouryo.ps1         OpenTouryo の Golden の比較（Comparer）
  rules.MultiPurposeAuthSite.psd1      MultiPurposeAuthSite の rules.psd1
  Compare-Detectors.ps1                置き換えの前後で、コミットごとの判定を比べる
```

導入先での配置（`-QualityGuardPath` の既定は `tools/ExpectationGuard`）：

| 原本 | 導入先 | 上書き |
| --- | --- | --- |
| `CheckExpectationChange.ps1`・`rules.common.psd1` | `<QualityGuardPath>/` | 印の行があれば上書き（写しは直さない） |
| `rules.sample.psd1` | `<QualityGuardPath>/rules.psd1` | **しない**（導入先が持つ） |
| `tests/*` | `<QualityGuardPath>/ExpectationGuard.Tests/` | 印の行があれば上書き |
| `ExpectationGuard.ps1` | `.claude/hooks/ExpectationGuard.ps1` | 印の行があれば上書き |
| `commit-msg` | `.githooks/commit-msg`（BOM 無し・LF） | 印の行があれば上書き |
| `expectation-change.yml` | `.github/workflows/expectation-change.yml` | **しない**（雛形。`-Force` のときだけ） |
| （本体が生成） | `.claude/settings.json` | **無いときだけ置く**。あれば登録の例を表示する |

**入れ直し（写し直し）のコミットには、トレーラー `Expectation-Change:` が要る。** 写しは仕組みのファイル（`Guard`）なので、
中身が同じでも、印の行の版（`<原本>@<sha>`）が変わるだけで「仕組みの変更」として commit-msg フックが止める（設計どおり。
VerifyCaTddForOT `8908524` で実測）。理由には、版の変化と中身が変わったかどうかを書く
（例：`Expectation-Change: 検出器の写しを入れ直した（印の行の版が fdbb27f → e57599f に変わっただけ。sha256 は同じ）`）。

## 2. 共通の処理（本体へ移したもの）

両方にあった処理。**中身は同じか、片方が他方の上位互換**だったので、本体に 1 つだけ持つ。

| 処理 | OpenTouryo | MultiPurposeAuthSite | 本体 |
| --- | --- | --- | --- |
| git の呼び出し（UTF-8 で受け取る・カレントを変えない・標準エラーを別に読む） | `Invoke-Git`（`OutFile` で blob をバイトのまま） | `Invoke-Git`（`Text` も返す） | 両方を持つ |
| 表示（パイプなら UTF-8 のバイトを直接書く。5.1 の化け対策） | `Write-Msg` | 同じ | 同じ ＋ `-Quiet` |
| `-Staged` / `-Commit` / `-Range`、MERGE_HEAD・マージ コミットの除外、空の木 | ○ | ○（同じ） | 同じ |
| 導入より前のコミットの除外（`-Range`） | 本体のパスが木にあるか | 同じ | 規則の `IntroducedBy`（省略時は本体の場所） |
| トレーラーの読み取り（`#` の行・`git commit -v` の切り取り線から後は見ない） | `Get-ExpectationTrailer` | `Get-Trailer`（名前を引数） | `Get-Trailer`。2026-11-10（#12）から、コミットごとの検査は git と同じ読み方の `Get-GitTrailers` |
| 仕組みのファイルの保護（変更・削除・名前の変更。追加は数えない） | ○ | ○ | 同じ。**本体と規則のファイル自身は自動で加える** |
| ファイルごとの差し引き（`diff -U0` を `diff --git` で分ける・`+++`/`---` を除く・`//` の行を数えない） | ○（NUnit） | ○（テスト） | 規則の `LineRules` |
| 呼び出しの引数の読み取り（文字列・文字リテラル・コメント・括弧の深さ） | — | `Get-CallArguments` | そのまま |
| 終了コード 0 / 1 / 2 | ○ | ○ | 同じ |

## 3. リポジトリごとの規則（`rules.psd1` へ移したもの）

| 規則のキー | OpenTouryo | MultiPurposeAuthSite |
| --- | --- | --- |
| `IntroducedBy` | `root/programs/CheckExpectationChange.ps1` | `root/CheckExpectationChange.ps1` |
| `DiffScope` | `root/programs/` | `root/programs/Tests/` |
| `ReviewScope` | （省略。リポジトリ全体） | （省略。リポジトリ全体） |
| `Guard`（共通に足すもの） | `CheckExpectationChange.ps1`・`CompareResult.ps1`（・`CompareGolden.ps1`） | `CheckExpectationChange.ps1`・`TestReport.cs` |
| `FileRules` | Golden：`root/programs/*/Frameworks/Tests/Golden/**/Result*.txt`、`Comparer` で正規化して比べる | — |
| `LineRules` テストの削除 | `Test`・`TestCase`・`TestCaseSource` | ＋ `Fact`・`Theory`・`SkippableFact`・`SkippableTheory`・`InlineData`・`MemberData`・`ClassData` |
| `LineRules` 無効化の追加 | `Ignore`・`Explicit`・`Assert.Ignore(`（名前「Ignore の追加」） | `Skip.If(`・`Skip.IfNot(`・`Skip =`・`SkipException(`・`Ignore`・`Explicit`（名前「Skip の追加」） |
| `LineRules` 根拠・検証の削除 | `[Basis(` | `.Verify(`・`.VerifyEqual(`、`Tests/UnitTests/` の下だけ `Assert.`・`[Basis(`（**1 つの規則**。`Match` の要素に `Paths`） |
| `KeyedArgumentRules` | — | `Report(id, title, viewpoint, basis)` の basis を id ごとに |
| `GeneratedRules` | — | `TESTCASES.md`（`Report`・`Step`・`Note`・`Target`・`Verify`・`VerifyEqual`・`Observe`・メソッド名。`TestCases-Unchanged:`） |
| `Reference` | `QUALITY.md 3 節` | `QUALITY.md 3 節` |

- **MultiPurposeAuthSite に固有だった 2 つ（basis の比較・`TESTCASES.md` の確認）は、汎用の規則の種類として本体に入れた**（作者判断・2026-11-06）。
  アプリ開発（#4）でも、根拠の ID・テスト仕様の生成物に使い回せる。
- psd1 にはスクリプトを書けないので、**固有の比べ方は `Comparer`（スクリプトのパス）で差し込む**。
  約束：`& <Comparer> -Pairs <Path・Expected・Actual の並び>` → 対ごとに `Path`・`Changed`・`Detail`。
  コミットごとに 1 回だけ呼ぶ（OpenTouryo の `2_RunAllTests.ps1 -List` を毎ファイル呼ばないため）。
- `TrailerRules`（#5 の `Found-By:`）：語彙に無い値は止め（1）、`RequiredWhen`（`fixed #NNN`）に当たるのに無ければ警告（0）。
  どちらのときも語彙の一覧を出し、`Meanings`（語 → 意味）があれば意味も並べる（2026-11-09。止まった人が規則のファイルを開かずに選べるように）。
  **`Found-By` は共通の規則（`rules.common.psd1`）に入れた**（#5・2026-11-06。語彙は Issue の 10 語のまま）。
  同じ `Name` の規則を `rules.psd1` に書くと置き換わる（二重に数えない）。集計は `git log --format='%h %(trailers:key=Found-By,valueonly,separator=|)' <範囲>`。
- **リポジトリ独自の語（`IndividualVocabulary`）と `Found-By: none`**（#23・2026-12-05）：MultiPurposeAuthSite から、適合性テスト（`conformance`）・相互運用（`interop`）を
  共通の語彙に足す提案。作者判断：**他リポジトリ独自の要求なので共通の語彙には足さず、汎用の仕組みにする。** `rules.psd1` の `IndividualVocabulary`
  （トレーラーの名前 → 語 → 意味）に足した語を、`individual:<語>` と書く（頭はリポジトリ側で変えられない固定。集計で共通の語と見分ける）。
  語彙の一覧の後ろに「（このリポジトリの語）」と意味を付けて出し、`individual:` を付け忘れた語は付けた行に直して出す。全トレーラーの規則（語彙のあるもの）に効く。
  同じ `Name` の規則で置き換える方法は、共通の語彙が増えても写らなくなるので使わない。
  あわせて、作者の要望（警告が嫌なので、当たる手段が無ければ入れる語）から `Found-By` に `none` を足した（`Tested-with: none` と同じ名前にそろえた。`N/A` は不採用）。
  **機能の追加などの `fixed #NNN` は `Found-By: none` で書き忘れの警告が消える**（以前は「付けない」＝警告が残っていた）。集計では `none` を数えない。
- **トレーラーは git と同じ読み方で読む**（#12・2026-11-10。`git interpret-trailers --parse`）。git はメッセージの最後の段落だけをトレーラーとして読み、
  集計（`%(trailers)`）もそれに従う。行のどこでも拾う読み方では、`Co-Authored-By` の前に空行で分けたトレーラーや全角の「：」が、検査は通るのに集計からだまって漏れる。
  規則のトレーラーと承認のトレーラー（`Expectation-Change`）について、git が読まない書き方（最後の段落に無い・最後の段落に本文が混じる・全角の「：」・
  名前の綴りの違い〔大文字・小文字・「-」・空白を除いて 1〜2 文字〕・値が空）を止める。名前の大文字・小文字の違いは止めない（git も区別しない）。
  件名と本文の文章の中の行は見ない（トレーラーらしい行だけの段落と、最後の段落の末尾に続く行だけを見る）。
  **最後の段落に無い `Expectation-Change:` は承認にしない**（以前は承認にしていた。OpenTouryo の 10 月以降の 192 件・MultiPurposeAuthSite の 336 件に該当は無い）。
- **止めたときの表示は、人がそのまま写して直せる形にする**（作者の要望。#12）：誤りごとに理由・書いた行・直した行（大文字・小文字や綴りの近い語は語彙の語に直し、
  無ければ `<手段>` のような Placeholder）、直した最後の段落（貼る形。git が読んでいた `Co-Authored-By` なども含む）、規則ごとの書き方（`Syntax`）・例（`Example`）・語彙と意味、
  コミットの直し方（段 2：`git commit -e -F "$(git rev-parse --git-path COMMIT_EDITMSG)"`。bash・PowerShell のどちらでも動く。`-Commit`・`-Range`：後のコミットでの承認と、管理者の迂回。書き直し〔`--amend`・`rebase -i`・force push〕は 2026-11-15 に外した。下の 10）。
  GitHub Actions では、誤りごとに `::error` の注釈も付ける。`Expectation-Change:` を書いたが誤っているときは、「トレーラーの無い期待値の変更」と見本ではなく「承認になっていない（直した行のとおりに直せば承認になる）」と出す（SANDBOX で「書いたのに無いと言われる」と読めたため）。段 2 で止まった後にこのコマンドで直してコミットでき、`%(trailers)` で読めることを、5.1 の commit-msg フックで確かめた。
- `Tested-with:`（`List`。`unit`・`e2e`・`golden`・`manual`・`none`）と `Reviewed-with:`（`VocabularyFiles` で `.claude/agents/*.md` の名前 ＋ `human`）を共通の規則に入れた（#12）。
  名前の `with` は小文字（作者判断）。役の語彙は**確かめるコミットの木（段 2 は索引）から取る**ので、役の定義を足したコミットでもその役を書ける。書き忘れの警告は #6 で付けた（下の `TrailerRequirements`）。
- **判定の用例の置き場所を選べる**（#13・2026-11-10。`install.ps1 -QualityGuardTestsPath`。既定は `<QualityGuardPath>/ExpectationGuard.Tests` のまま）：写した `Run-Tests.ps1` には、本体の場所（ルートから）を埋める（原本のままなら 1 つ上のフォルダを探す）。
  作者判断：OpenTouryo（`root/programs/ExpectationGuard.Tests`）・MultiPurposeAuthSite（`root/ExpectationGuard.Tests`）は、製品のソースの隣を避けて `root/files/tools/ExpectationGuard.Tests` へ動かす。本体は動かさない（フック・CI・`IntroducedBy` に響くため）
- **トレーラーの書き忘れ**（#6・2026-11-10。`TrailerRequirements`。止めない）：条件の組（`Message`・`Trailer`・`Paths`。すべて当たれば）なのに `Name` のトレーラー（`Value` があればそれに当たる値）が無ければ警告。`IgnoreLine` に当たる行（コメント・空行）だけの変更は数えない。
  共通の規則に 2 組：コード（`\.(cs|vb)$`）を変えたのに `Tested-with:` が無い（`none` で満たせる）、`Expectation-Change:` があるのに `Reviewed-with: opentouryo-expectation-reviewer` が無い。
  リポジトリの規則で組を足す（配列なのでつながる）。作者の提案：リスク「高」の場所の `fixed #NNN` に `Reviewed-with:`（`fixing` は数えない。レビュー役を回すのは `fixed` の前のため）。
  **`Reviewed-with:` を警告より強くしない（作者判断・2026-11-10）**：止める・差分の `patch-id` を値に入れて照らす・ハーネスのフックで証跡を作る・CI で独立に回す、を検討して不採用。
  理由：(1) レビュー → 直す → コミットの周回で、直すたびに patch-id が変わり、レビューのやり直しを機械が強いる。(2) 止めると、突き合わせ役を使えないとき（Copilot だけ・障害・上限）にコミットができなくなる
- **理由と差分の突き合わせ**（#6・2026-11-10）：承認の理由に Issue 番号・仕様の節が無ければ警告（`ApprovalReasonPatterns`。リポジトリの規則で足せる。止めない）。
  `-Json`（`-Staged`・`-Commit`）で、検出した一覧・承認の理由・差分のコマンドを出す。**検出した変更が無くても、トレーラーがあれば承認の理由を出す**（初回の計測の試しで判明。OpenTouryo `3bd7586d` は既存のアサーションの入力を書き換えて期待値を反転し、検出は 0 件、理由はあった。突き合わせ役は、そのときも差分全体と突き合わせる）。突き合わせ役 `opentouryo-expectation-reviewer`（`model: sonnet`。原本はこのフォルダ）を `-IncludeQualityGuard` で `.claude/agents` へ写す（`-Product` の有無によらない。印の行は YAML の前付けの中のコメント）。
  作者判断：記録は `Reviewed-with:`（新しいトレーラーを作らない）、時点はコミットの前、書式は警告、役は検出器と一緒に写す。既存の理由 31 件では、警告になるのは 3 件（Issue 番号の無い検出器の手入れ 2 件、MultiPurposeAuthSite のテストの ID だけのもの 1 件）
- `ReviewRules`（**要確認**。#3 の段階 5・2026-11-10）：止めない・トレーラーを求めない区分。ファイルごとに、パターンに当たる行の「足した数 − 消した数」が残れば一覧に出す
  （移しただけ・消しただけなら出ない。コメントの行は数えない）。終了コードは変えない。段 2・`-Commit`・`-Range` では一覧を表示し、GitHub Actions では足した行に注釈（`::notice`）を付ける。段 1 では見ない。
  `-PassThru` の結果の `Review`（`Kind`・`Path`・`Count`・`Lines`・`Hint`）。**共通の規則に 2 つ**（作者判断）：`[Obsolete]` の追加（属性の並び・`System.`・`ObsoleteAttribute` を含む）、
  `#pragma warning disable` の追加（`CS0618` を含むもの（`CS` を付けない `618` も）と、番号の無いもの＝すべての警告を消すもの）。
  **範囲は `ReviewScope`（リポジトリごとの規則。省略時はリポジトリ全体）で、`DiffScope` は使わない**（規則の `Paths` で、さらに絞る）。`DiffScope` はテストの在りかで、要確認が見たい製品のコードはその外にある。
  範囲は導入先が選ぶ（#13 の対話で聞く。作者判断）（MultiPurposeAuthSite の写し直しで分かった。`DiffScope` が `root/programs/Tests/` なので `a4ea8acc` の `[Obsolete]` が出ず、`399ac20b` の `disable 618` も当たらなかった。2026-11-10）。
  OpenTouryo の実際のコミット（`6e3bf4f9`・`794223a8`・`303611d5`。#653・#662）で、`[Obsolete]` と `#pragma` が行番号まで正しく出ることを確かめた。
  **CI はベース側の検出器で調べるので、要確認の注釈が PR に出るのは、この本体を写したコミットがベースに入った後の PR から。**

- **後のコミットでの承認**（#14・2026-11-15。作者判断）：`-Range`（CI）でだけ、範囲の中の後のコミットの `Expectation-Change-For: <sha> <理由>` を、
  前のコミットの承認として扱う（名前は承認のトレーラー＋`-For`）。止まったコミットのメッセージを書き直さずに直せる（下の 10）。
  `<sha>` は 7 文字以上の前方一致で、範囲の中の**そのコミットより前の 1 件**に当たること（当たらない・複数に当たるときは警告し、承認にしない。rebase・amend で sha が変わったときもこれ）。
  **1 行に sha は 1 つ、理由は必須**（書式の誤りは段 2・`-Commit` でも止める）。理由の書式の警告（`ApprovalReasonPatterns`）も同じに見る。
  `-Staged`・`-Commit` は後のコミットを見ない（同じコミットでも、調べる時点の HEAD で結果が変わらないように）。結果の `Approved` には「<理由>（後のコミット <sha> で承認）」と入る。
  **CI はベース側の検出器で調べるので、この書き方が効くのは、この本体を写したコミットがベースに入った後の PR から。**
  両リポジトリの `develop` はマージ コミットで取り込む（squash しない）ので、承認したコミットと承認の両方が履歴に残る。集計は `git log --format='%h %(trailers:key=Expectation-Change-For,valueonly,separator=|)' <範囲>`。
  **後のコミットで承認されたコミットは、トレーラーの書き方の誤りも止めずに警告にする**（2026-11-15。作者判断）：push したメッセージを書き直さない（下の 10）と決めたので、
  書き方の誤りにも、後のコミットのほかに直し方が要るため。誤った行は履歴に残り、集計に載らない（正しい行は承認の理由に書く）。判定の用例 L07〜L09。

- **提案の検査**（#18・2026-11-15。作者判断）：`-Proposed -MessageFile <文案>` は、今の作業ツリーの変更をすべてステージしたとして（`git add -A`）、`-Staged` と同じ規則で判定する。
  コーディング エージェントが、コミット メッセージの文案を人に出す前に使う（このリポジトリ・OpenTouryo・MultiPurposeAuthSite では、エージェントは `git add` しないので、commit-msg フックを直接動かしてもステージが空で、期待値の変更を見られない）。
  **一時的な索引**（今の索引の写しを `GIT_INDEX_FILE` で呼ぶ git にだけ渡す。プロセスの環境は変えない）に `git add -A` するので、本物の索引・作業ツリー・履歴は変えない（書くのは `.git/objects` の blob だけで、参照されないので gc で消える）。
  追跡していない新しいファイル（Golden の追加など）も見る。語彙は一時的な索引の木から取るので、同じ文案で足した役の定義も書ける。人が変更の一部だけをコミットすると判定は変わるが、そのときは commit-msg フックが改めて判定する。
  比べた方法：`git interpret-trailers --parse`（語彙・承認・書き忘れを見ない）、commit-msg フックを直接（ステージが空）、コミットして `git reset --soft HEAD~1`（状態を変える操作。不採用）。

## 4. 分かれていた点と、本体での扱い

| 点 | OpenTouryo | MultiPurposeAuthSite | 本体 |
| --- | --- | --- | --- |
| 仕組みのファイルを、ほかの規則でも見るか | 見ない（`continue`） | basis は見る | ファイル単位（`FileRules`）は見ない、キーごとの引数は見る（両方の今の判定どおり） |
| 検出の表示の桁 | 「テストの削除      :」（半角の空白） | 「テストの削除   :」 | 種類の最長に全角の空白でそろえる（`-PassThru` のオブジェクトが正） |
| 生成物の確認のスイッチ | — | `-CheckTestCases` | `-CheckGenerated`（**段階 4 で CI の呼び出しを変える**） |
| CI のジョブ名 | `expectation-change` | ＋ `testcases-regenerated` | 雛形は `expectation-change`・`generated-regenerated`・`expectation-guard-tests`。雛形は導入先が持つので、必須のチェックの名前は合わせてよい |
| 段 1：コマンドの書き込みの判定 | `git checkout`・`restore`・`reset` なども含む | 含まない | 共通の規則で **OpenTouryo の版（広い方）** |
| 段 1：単体テストの `Assert.`・`[Basis(` | — | 数えない（段 2・段 3 だけ） | 規則どおり数える（段 1 は止めないので、広くしても害は確認が増えるだけ） |
| 段 1：パスの当て方 | `/root/...` をどこでも | 同じ | `CLAUDE_PROJECT_DIR` からの相対パスに `^` で当てる |
| 文書の参照（「QUALITY.md 3 節」） | 固定 | 固定 | 規則の `Reference`（任意） |

## 5. 判定の用例（`tests/cases.psd1`）

一時のリポジトリで、`rules.test.psd1`（すべての種類を 1 つずつ持つ規則）を使って本体を動かす。
**本体の判定を固定するもので、導入先の規則を確かめるものではない。** 93 件（2026-11-15、提案の検査の Q01〜Q06 と、後のコミットでの承認の L01〜L09 を足した。Windows PowerShell 5.1・PowerShell 7 とも全件期待どおり。2026-11-11 は 78 件、2026-11-06 は 40 件）。
メッセージの `@SHA<番目>@` は、`Commits` のその番目のコミットの sha の先頭 8 文字に置き換わる（後のコミットでの承認の用例のため）。

| 区分 | 用例 |
| --- | --- |
| 検出する | テストの削除、Ignore（属性の並び）・Skip（xUnit）の追加、根拠（`[Basis]`）の削除、検証の削除（単体の Assert・E2E の Verify）、根拠（Report）の変更（複数行）、仕組みのファイルの変更（`.githooks`・規則のファイル自身・共通の規則の削除）、Golden の変更・追加・削除、コメント アウト、`-Staged`、語彙に無い `Found-By:`・`Tested-with:`（項目ごと）・`Reviewed-with:`（役の定義に無い）、git が読まないトレーラー（最後の段落に無い・本文が混じる・全角の「：」・名前の綴り）、最後の段落に無い・値の無い `Expectation-Change:`（承認にしない）、生成物の作り直しの漏れ、`-Range`、段 1（属性が減る Edit・Golden への Write・Golden を書き換えるコマンド・生成物の手での編集） |
| 検出しない（正しく） | 属性の引数の書き直し、テストの追加、仕組みのファイルの追加、正規化で消える Golden の差分、Report をファイルをまたいで移す、トレーラーでの承認、E2E の Assert の削除、`//` の行、語彙にある `Found-By:`・`Tested-with:`（括弧の中の「,」）・`Reviewed-with:`（役と human・同じコミット／ステージで足した役）、名前の大文字・小文字の違い、件名と本文の文章の中の `Found-By:`、生成物の作り直し・免除のトレーラー・条件式だけの変更、導入より前のコミット、段 1（テストの追加・規則の外のファイル） |
| 警告 | `fixed #NNN` に `Found-By:` が無い |
| 書き忘れ（警告） | コードを変えたのに `Tested-with:` が無い、`none` で満たす、コメント・空行だけの変更（C# の `//`・VB の `'`）とコード以外は数えない、期待値の変更に突き合わせ役の `Reviewed-with:` が無い（ほかの役では満たさない）、リポジトリの規則で組を足す（リスク「高」の場所の `fixed`）、`fixing` は数えない |
| 理由の書式（警告） | Issue 番号・仕様の節の無い理由は警告（承認にはなる）、`#NNN`・RFC と節・仕様の名前と節番号は警告しない、リポジトリの規則で書き方を足せる |
| 要確認（止めない） | `[Obsolete]` の追加（単独・属性の並び）、`#pragma warning disable CS0618`・`618`（`CS` なし）・番号の無い `#pragma warning disable` の追加、`DiffScope` の外のファイル、`ReviewScope` の外は出さない、出さないもの（コメントの中・ほかの番号の `#pragma`・消した・同じファイルの中で移した）、期待値の変更と同じコミット（止まり、要確認も出る） |
| 後のコミットでの承認（`-Range`） | 承認になる（範囲の中の前のコミット）、範囲に無い sha・前のコミットから後のコミットへは承認にならない、理由の無い行と 1 行に 2 つの sha は止める、`-Commit` は後の承認を見ない |
| 提案の検査（`-Proposed`） | ステージしていない削除・追跡していない Golden の追加・語彙に無いトレーラーを止める、理由のある文案と同じ文案で足した役は通る、ステージ済みとまだの両方を見る、**本物の索引を変えない**（用例ごとに確かめる） |
| 既知の取りこぼし | アサーションの値の反転、同じファイルの中での入れ替え |
| 過検出（既知） | テストを別のファイルへ移す |

既知の取りこぼし・過検出は、**今の判定を固定する**用例である。直したら用例も直す（直ったことが分かる）。

## 6. 置き換えの前後の比較（段階 4 の予行）

`docs/expectation-guard/Compare-Detectors.ps1` で、導入の後の全コミットを旧（各リポジトリの検出器）と新（本体＋下書きの規則）の `-Commit` にかけ、
終了コードと検出の一覧（承認済みのコミットは、旧が一覧を出さないので件数）を比べた。**読むだけで、両リポジトリは変えていない。**

| リポジトリ | 範囲 | 結果 |
| --- | --- | --- |
| MultiPurposeAuthSite | `a9b9ec13`（導入）〜 `fed34aa8` | 47 件すべて同じ（検出のあった 7 件はいずれも承認済みで、件数も同じ）。生成物の確認も、範囲全体・コミットごと（46 件。作り直しの漏れが出る `8c2c2fa0` を含む）とも同じ |
| OpenTouryo | `0aa3fbd6`（導入）〜 `6a0a419d` | 64 件すべて同じ（Golden を変えた 4 件は `CompareGolden.OpenTouryo.ps1` を通した） |

段階 4 では、写した本体と `rules.psd1` で同じ比較をやり直す（`-New` に写した本体、`-Rules` に導入先の `rules.psd1`）。

### 6.1 段 3（GitHub Actions）の実地の試験（SANDBOX・2026-11-06）

SANDBOX（NetDevInfraWGinOSSConsortium/Sandbox）に `install.ps1 -TargetRoot . -IncludeQualityGuard`（原本 `e1f2257`）で写し、PR で確かめた。

| PR | シナリオ | 結果 |
| --- | --- | --- |
| #1 | 導入の PR（ベースに検出器が無い） | PR 側の版を使い `::warning::` が出る。3 ジョブとも成功。判定の用例 40 件が `windows-latest` の 5.1 で全件期待どおり |
| #2 | トレーラーの無いテストの削除（`--no-verify` で段 2 を迂回） | `expectation-change` が失敗（「テストの削除」）。メッセージを書き直して force push すると成功（承認済み） |
| #3 | PR の中で `rules.psd1` を緩め、テストを消す | **ベース側の版（とベースの規則）で見るので失敗**（「仕組みの変更」「テストの削除」） |
| #4 | 写し（`rules.common.psd1`）を手で直す（トレーラー付き） | `expectation-change` は成功、`Verify copies` が PR に警告の注釈を出す。続けてトレーラーの無いコミットを足すと、検査は失敗し、**写しの検査も回る** |

- **雛形を直した：** 検査のステップが落ちると、後ろの `Verify copies` が飛ばされていた（#3 で判明）→ `if: always()` を足した。#4 で確かめた。
- 段 2（commit-msg）も SANDBOX の手元で動いた（トレーラー付きのコミットを承認済みとして通した）。
- 未確認：Linux・macOS の clone での commit-msg の実行属性（`100755` で入っていることは確かめた）。

| PR | シナリオ（#5 の `Found-By:`） | 結果 |
| --- | --- | --- |
| #5 | 写し直して `Found-By` の検査を入れる PR | 成功。**CI はベース側（検査の無い版）で見るので、検査が効くのはマージの後の PR から**（設計どおり） |
| #6 | `fixed #2` に `Found-By:` が無い／語彙にある値／語彙に無い値（`gut-feeling`） | 無いと警告の注釈でジョブは成功、語彙に無い値を足すと失敗。手元の commit-msg でも同じ（無い＝警告、誤り＝拒否） |
| #7・#8 | #12 の検出器に写し直す（#7）→ マージの後、誤ったトレーラー（最後の段落に無い・語彙の大文字・綴り）を `--no-verify` で入れる（#8） | #7 は成功（ベース側の旧版で見る）。#8 は `expectation-change` が失敗し、誤りごとに `::error` の注釈（書いた行 → 直した行）。表示どおり `git commit --amend` で直して force push すると成功（2026-11-10） |
| #8（続き） | 既存のトレーラー：テストの削除に、`Co-Authored-By` の前に空行で分けた／全角の「：」の／値の無い `Expectation-Change:`、`fixed #1` に `Found-By:` 無し | 手元の commit-msg は 3 件を拒否（4 件目は警告だけで通る）。CI は 3 件に `::error`、承認にしない、4 件目は `::warning`。表示どおり `git rebase -i` の reword で直して force push すると、3 件とも承認済みで成功（2026-11-10） |

## 7. 実測した落とし穴

- **`Import-PowerShellDataFile` を使わない。** PowerShell 7 から起動した git の sh で commit-msg フックが `powershell.exe`（5.1）を動かすと、
  `PSModulePath` が 7 のモジュールを先に指し、5.1 からこのコマンドレットが見えなくなる（「not recognized」で終了コード 2 → コミットが止まる）。
  本体は psd1 をデータだけの言語（`CheckRestrictedLanguage`）として読み、commit-msg は `env -u PSModulePath` で起動する（2026-11-06 に実測）。
- Windows PowerShell 5.1 の `ConvertTo-Json` は `<` `>` を `<` `>` にする。用例の置き換えの印は `@ROOT@` にした。
- `.ps1`・`.psd1` は BOM 付き UTF-8 で置く（5.1 は BOM 無しを ANSI として読む）。commit-msg は BOM 無し・LF（`install.ps1` が改行を LF にそろえて書く。導入先で CRLF にされないよう、導入先の `.gitattributes` で `eol=lf` にしておく）。

## 8. 検討事項の決定（2026-11-06・作者）

- このリポジトリの範囲を広げ、原本をここに置く（アプリ開発にも配れる形にする。#4）。
- 写しと原本の一致は、**印の行の SHA-256 と、写しの中身を比べて警告**に留める（`-VerifyCopy`。ネットワークを使わない）。
  ハッシュは写したときの中身（パスの埋め込みの後）に対するもので、「写した後に手で直していない」ことを確かめる。
- `.claude/settings.json` は無いときだけ置く（利用者の他の設定を壊さない）。
- PowerShell 5.1 で動くこと（両リポジトリの前提）を保つ。用例は 5.1・7 の両方で回した。

## 9. 段階 4 で各リポジトリが行うこと（メモ）

- `install.ps1 -TargetRoot <repo> -IncludeQualityGuard -QualityGuardPath <root/programs | root> -Force`
  （**`-Product` は付けない**＝検出器だけを写し、導入先の `AGENTS.md`・`CLAUDE.md`・スキルに触れない。`-Force` は自前の検出器を置き換えるため。
  本体が今の検出器と同じパスに来るので、`IntroducedBy` と手元のフックの設定は変わらない）。
- `docs/expectation-guard/` の下書きを `rules.psd1`（OpenTouryo は ＋ `CompareGolden.ps1`）として置く。
- 既存の `.github/workflows/expectation-change.yml` は雛形で上書きされない（`-Force` でも）ので、手で合わせる
  （判定の用例のジョブ・`Verify copies` を足す。**必須のチェックの名前（ジョブ名）は変えない**）。
- **自前の検出器のスイッチ名が雛形と違うとき**（MultiPurposeAuthSite の `-CheckTestCases` → 本体の `-CheckGenerated`）：
  CI は**ベース側の検出器**で調べるので、置き換えの PR だけはベース側が旧いスイッチしか知らない。yml を新しいスイッチに変えると、その PR のジョブが引数の誤りで落ちる。
  → ベース側の検出器がスイッチを持つかで選ぶ（例：`Select-String -LiteralPath $checker -Pattern '\$CheckGenerated\b' -Quiet` なら `-CheckGenerated`、無ければ旧いスイッチ）。
  マージの後は新しいスイッチだけになるので、分岐は後で外してよい（MultiPurposeAuthSite#335 で判明）。
- 置き換えのコミット自体が「仕組みの変更」になる。トレーラーを付ける。
- 共通の規則に `Found-By` の検査が入ったので、置き換えの前後の比較では、導入の後の `fixed #NNN` のコミットに**警告が増える**（終了コードは変わらない。過去のコミットに語彙に無い値は無い前提。比べるときに確かめる）。
- 結果（2026-11-09）：OpenTouryo#657（`2e4c48a7`。90 コミット）・MultiPurposeAuthSite#335（`f988f351`。62 コミット）とも、PowerShell 7・5.1 で判定が同じ（違いは `Found-By:` の警告だけ）。
  OpenTouryo は `352c464b` で `a815845`（`.claude/agents/` の追加ほか）に写し直した。

## 10. CI で止まったとき（復旧の手順）

PR の CI（段 3・`-Range`）は、範囲の中のマージでないコミットを 1 つずつ、そのコミットのメッセージで判定する（#14）。止まったら、上から順に選ぶ。止めたときの表示にも、同じ順で出る。

**push したコミットのメッセージは書き直さない**（`--amend`・`rebase` と force push。作者判断・2026-11-15）。
長く使う共有のブランチ（`5th_agent` など）では、ほかの人・セッションの手元が壊れ、ほかの人のコミットを消すおそれがある。止めたときの表示にも出さない。

1. **後のコミットで承認する**（履歴を書き換えない）：
   `git commit --allow-empty -m "期待値の変更を承認する" -m "Expectation-Change-For: <止まったコミットの sha> <何が・なぜ変わったか（Issue 番号）>"` を push する。
   1 行に 1 コミット。複数のコミットが止まったら、行を分ける（同じ最後の段落に並べる）。効くのは CI だけで、手元のフックの判定は変わらない。
   **トレーラーの書き方の誤り**（最後の段落に無い・全角の「：」・綴り・語彙に無い値など）で止まったときも、これで直す。理由に、直した行を書く
   （例：`Expectation-Change-For: 1a2b3c4d トレーラーの書き方の誤り（#NNN。直した行 Found-By: review-other-model）`）。誤った行は履歴に残り、集計には載らない。
   ベース側の検出器がこの書き方を知らない（写し直しの前）なら効かない。そのときは 2。
2. **後のコミットで直せないとき**：**管理者が、その PR だけ保護を迂回してマージする**（マージの画面の「Merge without waiting for requirements to be met」）。
   設定を変えず、ほかの PR に影響しない。GitHub の監査ログに残る。期待値を変えた理由を、PR のコメントに残す。
   - **使わない**：必須のチェックを外す（すべての PR で保護が効かなくなり、戻し忘れの危険がある）、ワークフローを止める（`gh workflow disable`。必須のチェックが結果を返さず、PR がかえって止まる）。
   - 両リポジトリの `develop`（2026-11-10）：必須のチェックは OpenTouryo が `expectation-change`、MultiPurposeAuthSite が `expectation-change`・`testcases-regenerated`。`enforce_admins` は無効（管理者は迂回できる）。
