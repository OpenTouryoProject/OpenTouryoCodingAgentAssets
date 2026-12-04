# 期待値の変更の検出器の、リポジトリごとの規則（rules.psd1）の見本（OpenTouryoCodingAgentAssets#3）。
#   install.ps1 -IncludeQualityGuard は、導入先に rules.psd1 が無いときだけ、これを rules.psd1 として置く（以後は導入先が持つ）。
#   共通の規則（rules.common.psd1）に、配列は足され、値は上書きされる。
#
#   書き方
#     - パスは git のパス（リポジトリのルートから。区切りは /）に当てる正規表現。
#     - 配列は、要素が 1 つでも @( ) で書く。
#     - psd1 にはスクリプトを書けない。固有の比べ方（正規化など）は、Comparer にスクリプトのパスを書いて差し込む。
#   rules.psd1 自体も仕組みのファイルなので、変えたコミットにはトレーラー Expectation-Change が要る。
@{
    # 導入の印。-Range は、このパスが木に無いコミット（導入より前）を見ない。省略時は本体の場所。
    #   入口を別に残す（本体を別の場所に置き、元のパスに呼び出しだけを残す）ときは、元のパスを書く。
    # IntroducedBy = 'tools/ExpectationGuard/CheckExpectationChange.ps1'

    # 行の差し引きで読む diff の範囲（git の pathspec。ルートから）。省略時はリポジトリ全体。
    #   要確認（ReviewRules）は、これを使わない（下の ReviewScope）。
    # DiffScope = @('src/')

    # 要確認（ReviewRules）で読む diff の範囲（git の pathspec。ルートから）。省略時はリポジトリ全体。
    #   テストの在りか（DiffScope）とは別に、製品のコードを含めて決める。規則の Paths で、さらに絞られる。
    # ReviewScope = @('src/')

    # 承認の理由の書式に足す書き方（共通の規則の ApprovalReasonPatterns に足される。どれにも当たらなければ警告）。
    #   例：テストの ID で Issue を指すリポジトリ（RT-352.1 など）
    # ApprovalReasonPatterns = @('\bRT-\d+')

    # 表示に添える、期待値の変更の定義の参照（例 'QUALITY.md 3 節'）。省略可。
    # Reference = 'QUALITY.md 3 節'

    # 仕組みのファイルに足すもの（比較のスクリプトなど）
    Guard = @(
        # '^tools/CompareResult\.ps1$'
    )

    # ------------------------------------------------------------------
    # 行の差し引き（ファイルごと）
    # ------------------------------------------------------------------
    #   Count = Removed … 当たる行が、足した数より多く消えたら検出（テストの削除・検証の削除）
    #   Count = Added   … 当たる行が、消した数より多く足されたら検出（Skip・Ignore の追加）
    #   Match の要素に Paths を書くと、そのパスのファイルでだけ当てる（1 行は、規則ごとに 1 回だけ数える）。
    #   属性の並び（[Test, Ignore("...")]）にも当たるよう、[ か , の直後を見る。
    LineRules = @(
        # アプリ開発の既定（OpenTouryoCodingAgentAssets#4・#8）：テストは NUnit、テストのプロジェクトは
        #   B層 <Webプロジェクト名>.Tests/・画面の E2E <Webプロジェクト名>.E2ETests/
        #   （スキル opentouryo-test-layer-b・opentouryo-test-e2e-web・TESTING.md 3 節）。別の置き場所なら Paths を合わせる。
        @{
            Name  = 'テストの削除'
            Paths = @('^(.+/)?[^/]+\.(E2E)?Tests/.+\.cs$')
            Count = 'Removed'
            Match = @(
                @{ Pattern = '[\[,]\s*(Test|TestCase|TestCaseSource)\s*[\],(]' }
            )
        }
        @{
            Name  = 'Ignore の追加'
            Paths = @('^(.+/)?[^/]+\.(E2E)?Tests/.+\.cs$')
            Count = 'Added'
            Match = @(
                @{ Pattern = '[\[,]\s*(Ignore|Explicit)\s*[\],(]|\bAssert\s*\.\s*Ignore\s*\(' }
            )
        }
        @{
            Name  = '根拠の削除'
            Paths = @('^(.+/)?[^/]+\.(E2E)?Tests/.+\.cs$')
            Count = 'Removed'
            Match = @(
                @{ Pattern = '[\[,]\s*Basis\s*\(' }
            )
        }
        @{
            Name  = '検証の削除'
            Paths = @('^(.+/)?[^/]+\.(E2E)?Tests/.+\.cs$')
            Count = 'Removed'
            Match = @(
                @{ Pattern = '\bAssert\s*\.|\bExpect\s*\(' }
            )
        }
    )

    # ------------------------------------------------------------------
    # ファイル単位の期待値（Golden など）
    # ------------------------------------------------------------------
    #   追加・削除は、それだけで期待値の変更。変更は、Comparer があればそれで比べ、無ければ差分があれば期待値の変更。
    #   Comparer（ルートからのパス）の呼び方 : & <Comparer> -Pairs <Path・Expected・Actual の並び>
    #     Expected・Actual は、変更の前・後の内容を書いた一時ファイル。
    #     返すもの : 対ごとに Path・Changed（真偽）・Detail（表示の補足。省略可）のオブジェクト
    #   CommandPattern は段 1 で、コマンドがこのファイルを書き換えそうかを見る。
    FileRules = @(
        # @{
        #     Name           = 'Golden'
        #     Paths          = @('^tests/Golden/.+/Result[^/]*\.txt$')
        #     Comparer       = 'tools/CompareGolden.ps1'
        #     CommandPattern = 'Golden'
        # }
    )

    # ------------------------------------------------------------------
    # 呼び出しの引数を、コミット全体でキーごとに比べる（根拠の変更など）
    # ------------------------------------------------------------------
    #   Call(…) の KeyIndex 番目の引数をキー、ValueIndex 番目を値とし、変わった・消えたキーを検出する。
    #   ファイルをまたいで移しただけなら数えない。引数は文字列の外の空白を除いて比べる（折り返しは数えない）。
    KeyedArgumentRules = @(
        # @{
        #     Paths       = @('^tests/.+\.cs$')
        #     Call        = 'Report'
        #     KeyIndex    = 0
        #     ValueIndex  = 3
        #     MinArgs     = 4
        #     RemovedName = '根拠の削除'
        #     ChangedName = '根拠の変更'
        # }
    )

    # ------------------------------------------------------------------
    # トレーラーの検査
    # ------------------------------------------------------------------
    #   トレーラーは git と同じ読み方で読む（メッセージの最後の段落だけ）。git が読まない書き方の行は止める。
    #   値の最初の語（List = $true なら「,」で分けた項目ごと。括弧の中の「,」では分けない）が語彙に無ければ止める（終了コード 1）。
    #   語彙は Vocabulary と、VocabularyFiles（確かめるコミットの木の、当たるファイルの名前。意味は VocabularyFilesMeaning の {0} にパス）。
    #   RequiredWhen（メッセージに当てる正規表現）に当たるのにトレーラーが無ければ、警告に留める。
    #   止めたとき・警告のときは、書き方（Syntax）・例（Example）・語彙と意味（Meanings）を出す。直した行で、語彙に近い語が無い所は Placeholder。
    #   Found-By・Tested-with・Reviewed-with（OpenTouryoCodingAgentAssets#5・#12）は共通の規則にある。同じ Name で書くと置き換える。
    # 書き忘れの組（共通の規則の TrailerRequirements に足される。OpenTouryoCodingAgentAssets#6）。止めない（警告）。
    #   組の中の条件（Message・Trailer・Paths）がすべて当たるのに、Name のトレーラー（Value があれば、それに当たる値）が無ければ警告する。
    #   例：リスク「高」の場所を fixed で変えたら、変更のレビュー役（opentouryo-change-reviewer。-Product で入る役の定義）
    # TrailerRequirements = @(
    #     @{ Name = 'Reviewed-with'; Message = '(?i)\bfixed\s+#\d+'; Paths = @('^src/Auth/'); Value = '^(opentouryo-change-reviewer|human)\b'; Hint = 'リスク「高」の場所なので、fixed の前に変更のレビュー役（opentouryo-change-reviewer）を回し、Reviewed-with: opentouryo-change-reviewer (<モデル ID>) を書く' }
    # )

    # リポジトリ独自の語（OpenTouryoCodingAgentAssets#23）。共通の規則の語彙を置き換えずに、トレーラーの名前ごとに語と意味を足す。
    #   コミットには「individual:<語>」と書く（例 Found-By: individual:conformance (#350 の適合性テスト)）。
    #   集計で共通の語と見分けられる。止めたときの語彙の一覧にも、意味と並べて出る。語には individual: を付けずに書く。
    # IndividualVocabulary = @{
    #     'Found-By' = @{
    #         'conformance' = '外部の適合性テスト（OpenID Foundation の Conformance Suite など）で見つけた。新しく回した場合も、test-added ではなくこちら'
    #         'interop'     = '他の実装・配置との相互運用（別のサイト・ブラウザの振る舞い・別の製品の RP や SP）で見つけた。きっかけが上流の作業なら upstream'
    #     }
    # }

    TrailerRules = @(
        # @{
        #     Name         = 'Spec-Id'
        #     Syntax       = 'Spec-Id: <仕様の ID>'
        #     Placeholder  = '<仕様の ID>'
        #     Example      = 'Spec-Id: EV-ORD-03'
        #     RequiredWhen = '(?i)\bfixed\s+#\d+'
        #     MissingHint  = '仕様の ID（EV-*・VAL-* など）を書く。'
        # }
    )

    # ------------------------------------------------------------------
    # 要確認（止めない・トレーラーを求めない。一覧と、CI の注釈に出すだけ）
    # ------------------------------------------------------------------
    #   ファイルごとに、Pattern に当たる行の「足した数 − 消した数」が残れば出す。コメントの行は数えない。
    #   [Obsolete] の追加・#pragma warning disable CS0618 の追加は、共通の規則にある。ここに書くと足される。
    ReviewRules = @(
        # @{
        #     Name    = 'ExcludeFromCodeCoverage の追加'
        #     Paths   = @('\.cs$')
        #     Pattern = '\[\s*ExcludeFromCodeCoverage\b'
        #     Hint    = '計測から外した理由を確かめる'
        # }
    )

    # ------------------------------------------------------------------
    # 生成物の作り直しの漏れ（-Range -CheckGenerated）
    # ------------------------------------------------------------------
    #   Sources のファイルで、Items に当たる内容（出てくる順）が変わったのに、Generated が変わっていなければ検出する。
    #   ExemptTrailer が範囲のコミットのどれかにあれば通す。
    #   Items の Take : All（引数をすべて）・First（最初の引数）・Name（name グループ）。label グループがあれば Label より優先。
    GeneratedRules = @(
        # @{
        #     Name           = 'TESTCASES.md'
        #     Generated      = 'tests/TESTCASES.md'
        #     Sources        = @('^tests/E2E/.+\.cs$')
        #     Items          = @(
        #         @{ Pattern = '(?<![\w])Report\s*\('; Take = 'All'; Label = 'Report' }
        #         @{ Pattern = '\.\s*(?<label>Step|Verify)\s*\('; Take = 'First' }
        #         @{ Pattern = 'public\s+(?:async\s+)?(?:Task|void)\s+(?<name>\w+)\s*\('; Take = 'Name'; Label = 'test' }
        #     )
        #     ExemptTrailer  = 'TestCases-Unchanged'
        #     Hint           = @('テストを回して TESTCASES.md を作り直してください。')
        #     CommandPattern = 'TESTCASES\.md'
        # }
    )
}
