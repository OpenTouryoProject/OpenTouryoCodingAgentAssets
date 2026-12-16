#Requires -Version 5.1
<#
.SYNOPSIS
    OpenTouryo 用のコーディングエージェント・アセットを、対象リポジトリへインストールする。

.DESCRIPTION
    src/instructions/AGENTS.md（概要）と src/skills/*（コードの書き方）を、
    プロダクトごとの規定の場所へ配置する。AGENTS.md から参照される本文（TESTING.md）と、
    作業の見える化のダッシュボードの見本（AGENT-DASHBOARD.sample.md）も、AGENTS.md と同じくルートへ置く。
    ダッシュボードの本体（AGENT-DASHBOARD.md）は git の管理外なので、導入先の .gitignore に 1 行足す（すでにあれば足さない。#19）。

    スキルは Agent Skills のオープン標準（SKILL.md）に準拠しているため全プロダクト共通で、
    配置先が異なるだけ。インストラクションのみプロダクト差分を吸収する。

      プロダクト   インストラクション                      スキル
      ---------------------------------------------------------------------
      claude       CLAUDE.md（AGENTS.md を @ import）      .claude/skills/
      copilot      .github/copilot-instructions.md（複製）  .github/skills/
      agents       AGENTS.md のみ                          .agents/skills/

    AGENTS.md はどのプロダクトでも対象リポジトリのルートに配置される（これが原本）。
    Claude Code は AGENTS.md を読まないため、@ import する CLAUDE.md を別途生成する。
    claude では、役の定義（src/agents：テスト先行の実装役・レビュー役と、変更のレビュー役）を .claude/agents へ置く。
    copilot では、同じ役の定義を Copilot の形（.github/agents/<名前>.agent.md）に変換して置く
    （model は書かない＝Copilot のモデルの書き方が原本と違うため。tools は Copilot の別名 read・search・edit・execute に直す）。

    **入れ直しで、導入先で手を入れたファイルを上書きしない**（OpenTouryoCodingAgentAssets#20）。
    書いたファイル（AGENTS.md・TESTING.md・CLAUDE.md など・役の定義・スキルの各ファイル）は、導入先のルートの目録
    .opentouryo-agent-assets.json に、原本の版・原本のパス・中身の sha256（改行と BOM の違いを除く）を記録する（コミットして残す）。
    入れ直すときは、ファイルごとに次のどれかにする。
      今回の中身と同じ           … 書かない（目録だけ更新）
      目録の sha256 と同じ       … 導入先で手を入れていないので、上書きする
      それ以外                   … 手を入れた（または記録が無い）ので、**飛ばして警告する**。-Force のときだけ上書きする
    スキルも 1 ファイルずつ判定する。原本で消えたファイルは、目録と同じなら消し、違えば残して警告する。目録に無いファイル（導入先で足した）には触れない。
    飛ばしたファイルに原本の変更を取り込むのは、エージェントが install/INSTALL.md の手順で行う（3 つの版を比べる）。
    チュートリアル（-IncludeTutorial。既存は上書きしない）と検出器の写し（-IncludeQualityGuard。自分の印を持つ）は、目録の対象外。

.PARAMETER Product
    インストール先プロダクト。claude / copilot / agents から複数指定可。

.PARAMETER TargetRoot
    インストール先リポジトリのルート。既定はカレントディレクトリ。

.PARAMETER Skill
    インストールするスキル名。省略時は全スキル。

.PARAMETER ExcludeSkill
    インストールしないスキル名。ワイルドカード可（例 opentouryo-project-setup*）。-Skill と併せて使わない。

.PARAMETER SkillsOnly
    スキルだけを入れる（-Product が要る）。AGENTS.md・TESTING.md・AGENT-DASHBOARD.sample.md・CLAUDE.md・
    .github/copilot-instructions.md・役の定義・.gitignore には触れない。
    **独自の AGENTS.md を持つリポジトリ**（OpenTouryo・MultiPurposeAuthSite）へ、こちらから入れる（プッシュ）ときに使う。
    スキルの写しは導入先の目録に記録し、入れ直しの判定は通常と同じ。

.PARAMETER Force
    このスクリプトが生成したものではない既存ファイルも上書きする。

.PARAMETER IncludeTutorial
    spec→テスト→plan→実装 の進め方を試す見本一式（src/docs 配下の全ファイル。
    docs/spec・docs/plan・docs/prompt）を、相対パスを保ったまま導入先の docs/ へ配置する。
    既定では配置しない（opt-in）。
    docs/spec・docs/plan は利用者が実仕様/実計画を置く作業ディレクトリのため、
    既存ファイルは上書きしない（上書きするには -Force）。

.PARAMETER IncludeQualityGuard
    期待値の変更の検出器（src/quality/ExpectationGuard。段 2・段 3）を導入先へ写す。既定では写さない（opt-in）。
    段 1（Claude Code の PreToolUse フック ExpectationGuard.ps1）は写さず、.claude/settings.json にも登録しない（使わない。
    確認の画面に何の変更かが出ず、人が機械的に許し、気付かないと止まったままになるため）。前の版が写したものが残っていれば、消すよう警告する。
      <QualityGuardPath>/CheckExpectationChange.ps1   本体
      <QualityGuardPath>/rules.common.psd1           共通の規則
      <QualityGuardPath>/rules.psd1                  リポジトリごとの規則（無いときだけ、rules.sample.psd1 から置く）
      <QualityGuardTestsPath>/                       判定の用例（Run-Tests.ps1。既定は <QualityGuardPath>/ExpectationGuard.Tests）
      .claude/agents/opentouryo-expectation-reviewer.md  突き合わせ役（期待値の変更の理由と差分。-Product の有無によらない）
      .githooks/commit-msg                           段 2（commit-msg フック）
      .github/workflows/expectation-change.yml       段 3（CI の雛形。無いときだけ置く。-Force でも上書きしない＝雛形の変更は手で合わせる）
    写したファイルの先頭付近に「expectation-guard-source: <原本の版> <原本のパス> sha256:<中身>」の行を書く。
    原本の版は、src/quality に最後に触れたコミット（検出器と関係の無いコミットの後に写し直しても、版の行は変わらない）。
    導入先の CI は本体の -VerifyCopy で、写しが写したときのままかを確かめる（ずれは警告）。
    この行のあるファイルは再実行で上書きする（**写しは直さず、原本を直して写し直す**）。
    品質の羅針盤（src/compass。OpenTouryoCodingAgentAssets#21）も一緒に置く。
      QUALITY.common.md                              共通の決まり（目録で管理する。手を入れていなければ上書き）
      QUALITY.procedures.md                          共通の手順（同上。CLAUDE.md の @ には入れない＝必要なときに読む）
      QUALITY.md                                    このリポジトリの中身（無いときだけ、QUALITY.sample.md から置く。以後は導入先が持つ）
    埋め方・既存の QUALITY.md を分ける手順は src/compass/INSTALL.md（エージェントが読む）。
    -Product claude なら、生成する CLAUDE.md が @QUALITY.common.md・@QUALITY.md を読み込む。

.PARAMETER QualityGuardPath
    -IncludeQualityGuard の本体を置くフォルダ（導入先のルートから）。既定は tools/ExpectationGuard。

.PARAMETER QualityGuardTestsPath
    -IncludeQualityGuard の判定の用例を置くフォルダ（導入先のルートから）。既定は <QualityGuardPath>/ExpectationGuard.Tests。
    製品のソースの隣を避け、道具の置き場所に分けるときに使う（例 root/files/tools/ExpectationGuard.Tests。OpenTouryoCodingAgentAssets#13）。
    置き場所を変えても、古い場所の写しは消さない（導入先で消す。INSTALL.md）。CI の雛形は無いときだけ置くので、既存の workflow のパスは手で直す。

    -IncludeQualityGuard だけで -Product を省くと、検出器と品質の羅針盤だけを写す（AGENTS.md・CLAUDE.md・スキルには触れない。目録は QUALITY.common.md・QUALITY.procedures.md の分だけ書く）。
    既に自前の検出器を持つリポジトリ（印の行の無いフック・検出器がある）を置き換えるときは、これに -Force を付ける
    （-Product と併せて -Force を付けると、導入先の AGENTS.md なども上書きされる）。

.EXAMPLE
    ./install.ps1 -Product claude -TargetRoot C:\git\MyApp
    Claude Code 向けに全スキルをインストールする。

.EXAMPLE
    ./install.ps1 -Product claude -TargetRoot C:\git\MyApp -IncludeQualityGuard
    スキルに加えて、期待値の変更の検出器を tools/ExpectationGuard/ とフック・CI の場所へ写す。

.EXAMPLE
    ./install.ps1 -Product claude -TargetRoot C:\git\MyApp -IncludeTutorial
    スキルに加えて、評価用チュートリアル一式（src/docs 配下の全ファイル）も docs/ へ配置する。

.EXAMPLE
    ./install.ps1 -TargetRoot $env:OT_OTR_PATH -IncludeQualityGuard -QualityGuardPath root/programs -Force
    検出器だけを写す（インストラクション・スキルには触れない）。自前の検出器を置き換える場合。

.EXAMPLE
    ./install.ps1 -Product claude,copilot -Skill opentouryo-layer-d,opentouryo-layer-b
    Claude Code と GitHub Copilot 向けに、D層とB層のスキルのみをインストールする。

.EXAMPLE
    ./install.ps1 -Product claude -SkillsOnly -TargetRoot $env:OT_MPAS_PATH -Skill opentouryo-dev-environment
    独自の AGENTS.md を持つリポジトリへ、スキルだけを入れる。

.EXAMPLE
    ./install.ps1 -Product agents -WhatIf
    実際には書き込まず、何が行われるかを表示する。
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateSet('claude', 'copilot', 'agents')]
    [string[]]$Product,

    [string]$TargetRoot = (Get-Location).Path,

    [string[]]$Skill,

    [string[]]$ExcludeSkill,

    [switch]$SkillsOnly,

    [switch]$Force,

    [switch]$IncludeTutorial,

    [switch]$IncludeQualityGuard,

    [string]$QualityGuardPath = 'tools/ExpectationGuard',

    [string]$QualityGuardTestsPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# このスクリプトが生成したファイルの目印。再実行時の安全な上書き判定に使う。
$GeneratedMarker = '<!-- opentouryo-agent-assets:generated -->'

$SourceRoot = Split-Path -Parent $PSScriptRoot
$InstructionsSource = Join-Path $SourceRoot 'src/instructions/AGENTS.md'
# AGENTS.md から参照される本文（AGENTS.md と同じく、導入先のルートへ置く）
$InstructionsExtraSources = @('src/instructions/TESTING.md', 'src/instructions/AGENT-DASHBOARD.sample.md') | ForEach-Object { Join-Path $SourceRoot $_ }
# 作業の見える化のダッシュボード（主のセッションが書き続ける。git の管理外。#19）
$DashboardFile = 'AGENT-DASHBOARD.md'
# 書いたファイルの目録（導入先のルート。#20）
$ManifestFile = '.opentouryo-agent-assets.json'
$SkillsSource = Join-Path $SourceRoot 'src/skills'
# 役の定義（Claude Code のサブ エージェント。TESTING.md 5 の実装役・レビュー役と、AGENTS.md の変更のレビュー役）
$AgentsSource = Join-Path $SourceRoot 'src/agents'
$DocsSource = Join-Path $SourceRoot 'src/docs'
# 品質の羅針盤（-IncludeQualityGuard と一緒に置く。#21）。src/quality の外に置く
#   （検出器の写しの版は src/quality に最後に触れたコミットなので、羅針盤を直すたびに写しの版の行が変わらないように）
$CompassSource = Join-Path $SourceRoot 'src/compass'

# プロダクト別のスキル配置先。
# 補足: Copilot は .github/skills / .claude/skills / .agents/skills のいずれも走査するため、
#       claude と copilot を併用する場合は .claude/skills に寄せて重複を避けることもできる。
$SkillDestinations = @{
    claude  = '.claude/skills'
    copilot = '.github/skills'
    agents  = '.agents/skills'
}

function Resolve-Skills {
    param([string[]]$Requested)

    $available = Get-ChildItem -Path $SkillsSource -Directory |
        Where-Object { Test-Path (Join-Path $_.FullName 'SKILL.md') }

    if (-not $available) {
        throw "スキルが見つかりません: $SkillsSource"
    }

    # powershell -File で渡すと配列が「a,b」の 1 つの文字列になるので、カンマでも分ける。
    $Requested = @($Requested | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $excludes = @($ExcludeSkill | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

    if (-not $Requested) {
        foreach ($pat in $excludes) {
            if ($pat) { $available = @($available | Where-Object { $_.Name -notlike $pat }) }
        }
        if (-not $available) { throw "-ExcludeSkill で、スキルが 0 件になりました: $($excludes -join ', ')" }
        return $available
    }

    $unknown = $Requested | Where-Object { $_ -notin $available.Name }
    if ($unknown) {
        throw ("不明なスキル: {0}`n利用可能: {1}" -f ($unknown -join ', '), ($available.Name -join ', '))
    }

    return $available | Where-Object { $_.Name -in $Requested }
}

# 役の定義（Claude Code の形）を Copilot の形（.github/agents/*.agent.md）へ変換する。
#   frontmatter の model は外す（Copilot の model は実行時の ID で、原本の sonnet・opus とは書き方が違う。推測の値を配らない）。
#   tools は Copilot の別名へ直す（Read→read、Grep・Glob→search、Edit・Write・MultiEdit→edit、Bash・PowerShell→execute）。
#   tools が無ければ書かない（すべてのツール）。本文はそのまま。
function Convert-AgentToCopilot {
    param([string]$Text)
    $m = [regex]::Match($Text, '\A---\r?\n(?<fm>.*?)\r?\n---\r?\n(?<body>.*)\z', [System.Text.RegularExpressions.RegexOptions]::Singleline)
    if (-not $m.Success) { throw '役の定義に frontmatter がありません' }
    $map = @{ read = 'read'; grep = 'search'; glob = 'search'; edit = 'edit'; write = 'edit'; multiedit = 'edit'; bash = 'execute'; powershell = 'execute' }
    $lines = @()
    foreach ($line in ($m.Groups['fm'].Value -split '\r?\n')) {
        if ($line -match '^model\s*:') { continue }
        if ($line -match '^tools\s*:\s*(?<v>.+)$') {
            $names = @()
            foreach ($t in ($Matches['v'] -split ',')) {
                $k = $t.Trim().ToLowerInvariant()
                if (-not $map.ContainsKey($k)) { throw "Copilot の別名に直せないツール: $k" }
                if ($names -notcontains $map[$k]) { $names += $map[$k] }
            }
            $line = 'tools: [' + (($names | ForEach-Object { "'$_'" }) -join ', ') + ']'
        }
        $lines += $line
    }
    "---`n" + ($lines -join "`n") + "`n---`n" + $m.Groups['body'].Value
}

function Write-AssetFile {
    param(
        [string]$Path,
        [string]$Content
    )

    if (Test-Path $Path) {
        # UTF-8 で読む（Windows PowerShell 5.1 の Get-Content 既定は ANSI で、
        # UTF-8 の日本語を誤読して文字化けする。.NET は BOM 検出＋UTF-8 既定）。
        $existing = [System.IO.File]::ReadAllText($Path)
        if ($existing -notlike "*$GeneratedMarker*" -and -not $Force) {
            Write-Warning "スキップ（既存ファイルを保護）: $Path`n  上書きするには -Force を指定してください。"
            return
        }
    }

    if ($PSCmdlet.ShouldProcess($Path, '書き込み')) {
        $dir = Split-Path -Parent $Path
        if (-not (Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
        # BOM なし UTF-8。エージェント・Git の双方で扱いやすい。
        # Windows PowerShell 5.1 では -Encoding utf8 が BOM 付きになるため、.NET で直接書く
        # （utf8NoBOM は PowerShell 6+ 専用。5.1 でも動くようにこの方式を採る）。
        [System.IO.File]::WriteAllText($Path, $Content, (New-Object System.Text.UTF8Encoding($false)))
        Write-Host "  書き込み: $Path"
    }
}

# 導入先の .gitignore に、行が無ければ足す（ファイルが無ければ作る）。今の改行と文字コード（BOM の有無）を保つ。
function Add-GitIgnoreLine {
    param(
        [string]$Line,
        [string]$Comment
    )
    $path = Join-Path $TargetRoot '.gitignore'
    $text = ''
    $hasBom = $false
    if (Test-Path -LiteralPath $path) {
        $bytes = [System.IO.File]::ReadAllBytes($path)
        $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
        $text = [System.IO.File]::ReadAllText($path)
    }
    $lines = @($text -split "`r?`n" | ForEach-Object { $_.Trim() })
    if ($lines -contains $Line -or $lines -contains "/$Line") {
        Write-Host "  そのまま（すでにある）: .gitignore の $Line"
        $script:manifest.gitignore = @($script:manifest.gitignore) + $Line
        return
    }
    if ($PSCmdlet.ShouldProcess($path, ".gitignore に $Line を足す")) {
        $nl = $(if ($text -match "`r`n") { "`r`n" } else { "`n" })
        $add = $(if ($text -ne '' -and -not $text.EndsWith("`n")) { $nl } else { '' }) + "# $Comment$nl$Line$nl"
        [System.IO.File]::WriteAllText($path, $text + $add, (New-Object System.Text.UTF8Encoding($hasBom)))
        Write-Host "  足した: .gitignore に $Line"
    }
    $script:manifest.gitignore = @($script:manifest.gitignore) + $Line
}

# ---- 目録（.opentouryo-agent-assets.json。#20） ----
#   files：導入先のルートからのパス → @{ revision = 書いたときの原本の版; source = 原本のパス; sha256 = 書いた中身 }
#     版はファイルごとに持つ（飛ばしたファイルは前の版のまま残る。install/INSTALL.md が「前に配った版」を作るのに使う）
#   gitignore：.gitignore に足した行

# 中身の sha256。改行（CRLF/LF）と先頭の BOM の違いは除く（導入先の checkout の改行で「手を入れた」と見ないため）。
#   NUL を含むもの（バイナリ）は、そのままのバイトで計算する。
function Get-AssetHash {
    param([byte[]]$Bytes)
    $b = $Bytes
    if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) {
        $t = New-Object byte[] ($b.Length - 3)
        [Array]::Copy($b, 3, $t, 0, $t.Length)
        $b = $t
    }
    if ([Array]::IndexOf($b, [byte]0) -lt 0) {
        $enc = New-Object System.Text.UTF8Encoding($false)
        $b = $enc.GetBytes(($enc.GetString($b) -replace "`r`n", "`n"))
    }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    return ([BitConverter]::ToString($sha.ComputeHash($b)) -replace '-', '').ToLowerInvariant()
}

# 原本の版（HEAD）。+dirty は付けない（ファイルごとに Get-FileRevision で付ける）
function Get-AssetRevision {
    $rev = & git -C $SourceRoot rev-parse --short=12 HEAD 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $rev) { return 'unknown' }
    return $rev
}

# ファイルごとの原本の版。そのファイルの原本（$Source の src/… の部分）か install.ps1 に未コミットの変更があれば +dirty。
#   原本の src 全体を見ると、写していないファイル（-IncludeTutorial なしの src/docs など）の変更でも +dirty になり、
#   中身が HEAD と同じなのに「前に配った版」（install/INSTALL.md 2）を作れなくなるため（OpenTouryoCodingAgentAssets#23 の写し直しで判明）。
#   原本のパスを持たない生成物（CLAUDE.md）は、元になる src/instructions を見る。
function Get-FileRevision {
    param([string]$Source)
    if ($script:assetRevision -eq 'unknown') { return 'unknown' }
    $paths = @('install/install.ps1')
    if ($Source -match '^(src/[^\s（(]+)') { $paths += $Matches[1] } else { $paths += 'src/instructions' }
    $dirty = & git -C $SourceRoot status --porcelain -- $paths 2>$null
    if ($dirty) { $script:assetDirty = $true; return ($script:assetRevision + '+dirty') }
    return $script:assetRevision
}

function Read-Manifest {
    $path = Join-Path $TargetRoot $ManifestFile
    $m = @{ revision = $null; files = @{}; gitignore = @() }
    if (Test-Path -LiteralPath $path) {
        $j = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json
        $m.revision = $j.revision
        if ($j.files) {
            foreach ($pr in $j.files.PSObject.Properties) {
                $rev = $(if ($pr.Value.PSObject.Properties['revision']) { $pr.Value.revision } else { $j.revision })
                $m.files[$pr.Name] = @{ revision = $rev; source = $pr.Value.source; sha256 = $pr.Value.sha256 }
            }
        }
        if ($j.PSObject.Properties['gitignore'] -and $j.gitignore) { $m.gitignore = @($j.gitignore) }
    }
    return $m
}

# JSON の文字列（PS 5.1 と 7 で ConvertTo-Json の書き方が違うので、手で書く）
function ConvertTo-JsonString {
    param([string]$Text)
    return '"' + ($Text -replace '\\', '\\' -replace '"', '\"') + '"'
}

function Save-Manifest {
    $path = Join-Path $TargetRoot $ManifestFile
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('{')
    $lines.Add('  "note": "install.ps1 が書いたファイルの目録（OpenTouryoCodingAgentAssets#20）。入れ直しで、導入先で手を入れたファイルを見分けるのに使う。install.ps1 と install/INSTALL.md の手順のほかで直さない",')
    $lines.Add('  "source": "OpenTouryoCodingAgentAssets",')
    # 全体の版：今回書いたファイルのどれかが +dirty なら +dirty
    $lines.Add('  "revision": ' + (ConvertTo-JsonString ($script:assetRevision + $(if ($script:assetDirty) { '+dirty' } else { '' }))) + ',')
    $lines.Add('  "files": {')
    $keys = @([string[]]$script:manifest.files.Keys | Sort-Object -CaseSensitive)
    for ($i = 0; $i -lt $keys.Count; $i++) {
        $e = $script:manifest.files[$keys[$i]]
        $comma = $(if ($i -lt $keys.Count - 1) { ',' } else { '' })
        $lines.Add(('    {0}: {{ "revision": {1}, "source": {2}, "sha256": "{3}" }}{4}' -f (ConvertTo-JsonString $keys[$i]), (ConvertTo-JsonString $e.revision), (ConvertTo-JsonString $e.source), $e.sha256, $comma))
    }
    $lines.Add('  },')
    $lines.Add('  "gitignore": [' + ((@($script:manifest.gitignore | Sort-Object -Unique) | ForEach-Object { ConvertTo-JsonString $_ }) -join ', ') + ']')
    $lines.Add('}')
    if ($PSCmdlet.ShouldProcess($path, '目録を書く')) {
        [System.IO.File]::WriteAllText($path, (($lines -join "`n") + "`n"), (New-Object System.Text.UTF8Encoding($false)))
        Write-Host "  目録: $ManifestFile（$($keys.Count) ファイル）"
    }
}

# 目録で管理するファイルを書く（#20）。$Rel は導入先のルートからのパス（/ 区切り）、$Source は原本のパス（目録に記録）。
function Write-ManagedFile {
    param(
        [string]$Rel,
        [byte[]]$Bytes,
        [string]$Source
    )
    $path = Join-Path $TargetRoot $Rel
    $newHash = Get-AssetHash $Bytes
    $entry = $null
    if ($script:manifest.files.ContainsKey($Rel)) { $entry = $script:manifest.files[$Rel] }
    if (Test-Path -LiteralPath $path) {
        $curHash = Get-AssetHash ([System.IO.File]::ReadAllBytes($path))
        if ($curHash -eq $newHash) {
            $script:manifest.files[$Rel] = @{ revision = (Get-FileRevision $Source); source = $Source; sha256 = $newHash }
            $script:assetCount.same++
            return
        }
        if (-not ($entry -and $entry.sha256 -eq $curHash)) {
            if (-not $Force) {
                $why = $(if ($entry) { '目録の中身と違う＝導入先で手を入れた' } else { '目録に記録が無い＝手を入れたか分からない' })
                Write-Warning "スキップ（$why）: $Rel`n  原本の変更を取り込むには install/INSTALL.md の手順（エージェント）、上書きするには -Force。"
                $script:assetSkipped += $Rel
                return
            }
            Write-Warning "上書き（-Force。導入先の手入れは消える）: $Rel"
        }
    }
    if ($PSCmdlet.ShouldProcess($path, '書き込み')) {
        $dir = Split-Path -Parent $path
        if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        [System.IO.File]::WriteAllBytes($path, $Bytes)
        Write-Host "  書き込み: $Rel"
        $script:manifest.files[$Rel] = @{ revision = (Get-FileRevision $Source); source = $Source; sha256 = $newHash }
        $script:assetCount.written++
    }
}

function Write-ManagedText {
    param([string]$Rel, [string]$Content, [string]$Source)
    Write-ManagedFile -Rel $Rel -Bytes ((New-Object System.Text.UTF8Encoding($false)).GetBytes($Content)) -Source $Source
}

# スキルを 1 ファイルずつ書く。原本で消えたファイルは、目録と同じなら消し、手を入れていれば残す。目録に無いファイルには触れない。
function Install-Skills {
    param(
        [string]$DestinationRel,
        [System.IO.DirectoryInfo[]]$Skills
    )

    foreach ($s in $Skills) {
        $skillRel = "$DestinationRel/$($s.Name)"
        $srcRoot = $s.FullName
        $written = @{}
        foreach ($f in Get-ChildItem -Path $srcRoot -Recurse -File) {
            $sub = ($f.FullName.Substring($srcRoot.Length).TrimStart('\', '/') -replace '\\', '/')
            $rel = "$skillRel/$sub"
            $written[$rel] = $true
            Write-ManagedFile -Rel $rel -Bytes ([System.IO.File]::ReadAllBytes($f.FullName)) -Source "src/skills/$($s.Name)/$sub"
        }
        foreach ($old in @([string[]]$script:manifest.files.Keys | Where-Object { $_.StartsWith("$skillRel/") -and -not $written.ContainsKey($_) })) {
            $path = Join-Path $TargetRoot $old
            if (-not (Test-Path -LiteralPath $path)) { $script:manifest.files.Remove($old); continue }
            if ($Force -or (Get-AssetHash ([System.IO.File]::ReadAllBytes($path))) -eq $script:manifest.files[$old].sha256) {
                if ($PSCmdlet.ShouldProcess($path, '原本で消えたファイルを消す')) {
                    Remove-Item -LiteralPath $path -Force
                    $script:manifest.files.Remove($old)
                    Write-Host "  消す（原本で消えた）: $old"
                }
            }
            else {
                Write-Warning "残す（原本で消えたが、導入先で手を入れた）: $old"
                $script:assetSkipped += $old
            }
        }
        Write-Host "  配置: $skillRel"
    }
}

# ---- 期待値の変更の検出器（-IncludeQualityGuard） ----

$QualitySource = Join-Path $SourceRoot 'src/quality/ExpectationGuard'
# 写したファイルの印。本体（CheckExpectationChange.ps1 -VerifyCopy）と同じ。
$QualityMarker = 'expectation-guard-source:'

# 原本の版（src/quality に最後に触れたコミット。原本に未コミットの変更があれば +dirty）
#   HEAD にしない：検出器と関係の無いコミットの後に写し直すと、中身が同じでも版の行だけが変わり、
#   導入先で「仕組みの変更」（トレーラーが要る）になるため（OpenTouryo 45cc9114 で判明）。
function Get-GuardRevision {
    $rev = & git -C $SourceRoot log -1 --format=%h --abbrev=12 -- 'src/quality' 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $rev) { return 'unknown' }
    $dirty = & git -C $SourceRoot status --porcelain -- 'src/quality' 2>$null
    if ($dirty) { $rev += '+dirty' }
    return $rev
}

# 本体の Get-CopyHash と同じ計算（改行を LF にそろえ、印の行を除いた残りの SHA-256）
function Get-GuardHash {
    param([string]$Text)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $bytes = (New-Object System.Text.UTF8Encoding($false)).GetBytes(($Text -replace "`r`n", "`n"))
    return ([BitConverter]::ToString($sha.ComputeHash($bytes)) -replace '-', '').ToLowerInvariant()
}

function Test-GuardCopy {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    $head = @([System.IO.File]::ReadAllLines($Path) | Select-Object -First 3)
    return [bool]($head | Where-Object { $_ -match ('^\s*#.*' + [regex]::Escape($QualityMarker)) })
}

# 原本を写す。印の行を先頭（shebang・YAML の前付け「---」があればその次＝前付けの中の YAML のコメント）に入れる。
#   -Template : 雛形。無いときだけ置き、以後は導入先が持つ（印の行は付けるが、中身の検査はしない＝sha256:-）
#   -NoMarker : 印の行を付けない（rules.psd1。導入先が持つ）
function Copy-GuardFile {
    param(
        [string]$Source,
        [string]$Destination,
        [hashtable]$Replace = @{},
        [switch]$Bom,
        [switch]$Template,
        [switch]$NoMarker
    )

    $exists = Test-Path -LiteralPath $Destination
    if ($exists) {
        # 雛形・導入先が持つファイルは、-Force でも上書きしない（導入先の固有の設定を失うため。OpenTouryo#657 で判明）
        if ($NoMarker -or $Template) {
            Write-Host "  そのまま（導入先が持つ）: $Destination"
            if ($Template) { Write-Host "    雛形の変更は手で合わせる（原本: $($Source.Substring($SourceRoot.Length).TrimStart('\', '/') -replace '\\', '/')）" }
            return
        }
        elseif (-not (Test-GuardCopy $Destination) -and -not $Force) {
            Write-Warning "スキップ（既存ファイルを保護）: $Destination`n  上書きするには -Force を指定してください。"
            return
        }
    }

    $text = [System.IO.File]::ReadAllText($Source) -replace "`r`n", "`n"
    foreach ($k in $Replace.Keys) { $text = $text.Replace($k, $Replace[$k]) }

    if (-not $NoMarker) {
        $relSource = ($Source.Substring($SourceRoot.Length).TrimStart('\', '/') -replace '\\', '/')
        $hash = $(if ($Template) { '-' } else { Get-GuardHash $text })
        $marker = "# $QualityMarker OpenTouryoCodingAgentAssets@$script:guardRevision $relSource sha256:$hash"
        $lines = New-Object System.Collections.ArrayList
        $lines.AddRange(@($text -split "`n"))
        $at = $(if ($lines.Count -gt 0 -and ($lines[0].StartsWith('#!') -or $lines[0] -eq '---')) { 1 } else { 0 })
        $lines.Insert($at, $marker)
        $text = ($lines -join "`n")
    }

    if ($PSCmdlet.ShouldProcess($Destination, '写す')) {
        $dir = Split-Path -Parent $Destination
        if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        # .ps1・.psd1 は BOM 付き UTF-8（Windows PowerShell 5.1 は BOM 無しを ANSI として読み、日本語が化ける）。
        # commit-msg は sh が読むので BOM 無し・LF。
        [System.IO.File]::WriteAllText($Destination, $text, (New-Object System.Text.UTF8Encoding($Bom.IsPresent)))
        Write-Host "  写す: $Destination"
    }
}

function Install-QualityGuard {
    if (-not (Test-Path $QualitySource)) {
        throw "検出器の原本が見つかりません: $QualitySource"
    }
    $script:guardRevision = Get-GuardRevision

    $rel = ($QualityGuardPath -replace '\\', '/').Trim('/')
    if (-not $rel -or $rel -eq '.') { $checker = 'CheckExpectationChange.ps1' } else { $checker = "$rel/CheckExpectationChange.ps1" }
    $checkerWin = $checker -replace '/', '\'
    $testsRel = $(if ($QualityGuardTestsPath) { ($QualityGuardTestsPath -replace '\\', '/').Trim('/') } elseif (-not $rel -or $rel -eq '.') { 'ExpectationGuard.Tests' } else { "$rel/ExpectationGuard.Tests" })
    $testsWin = ($testsRel -replace '/', '\') + '\Run-Tests.ps1'
    # Run-Tests.ps1 が本体を探す場所（ルートから。本体が導入先のルートなら '.'）
    $checkerDir = $(if (-not $rel -or $rel -eq '.') { '.' } else { $rel })
    $replace = @{ '@@CHECKER@@' = $checker; '@@CHECKER_WIN@@' = $checkerWin; '@@TESTS_WIN@@' = $testsWin; '@@CHECKER_DIR@@' = $checkerDir }

    $dest = Join-Path $TargetRoot $rel
    Write-Host "  原本の版: OpenTouryoCodingAgentAssets@$script:guardRevision"
    Copy-GuardFile -Source (Join-Path $QualitySource 'CheckExpectationChange.ps1') -Destination (Join-Path $dest 'CheckExpectationChange.ps1') -Bom
    Copy-GuardFile -Source (Join-Path $QualitySource 'rules.common.psd1') -Destination (Join-Path $dest 'rules.common.psd1') -Bom
    Copy-GuardFile -Source (Join-Path $QualitySource 'rules.sample.psd1') -Destination (Join-Path $dest 'rules.psd1') -Bom -NoMarker

    $testsSource = Join-Path $QualitySource 'tests'
    foreach ($f in Get-ChildItem -Path $testsSource -File) {
        Copy-GuardFile -Source $f.FullName -Destination (Join-Path (Join-Path $TargetRoot $testsRel) $f.Name) -Replace $replace -Bom
    }

    Copy-GuardFile -Source (Join-Path $QualitySource 'commit-msg') -Destination (Join-Path $TargetRoot '.githooks/commit-msg') -Replace $replace
    # 突き合わせ役（OpenTouryoCodingAgentAssets#6）。検出器の一部なので、-Product の有無によらず写す
    Copy-GuardFile -Source (Join-Path $QualitySource 'opentouryo-expectation-reviewer.md') -Destination (Join-Path $TargetRoot '.claude/agents/opentouryo-expectation-reviewer.md') -Replace $replace
    Copy-GuardFile -Source (Join-Path $QualitySource 'expectation-change.yml') -Destination (Join-Path $TargetRoot '.github/workflows/expectation-change.yml') -Replace $replace -Template

    # 段 1（Claude Code の PreToolUse フック）は使わない（写さない・登録しない）。前の版が写したものが残っていれば、消すよう知らせる。
    #   settings.json は利用者の他の設定も持つので、書き換えない。
    $oldHook = Join-Path $TargetRoot '.claude/hooks/ExpectationGuard.ps1'
    if (Test-Path -LiteralPath $oldHook) {
        Write-Warning "段 1 は使わなくなった。前の版が写した $oldHook を消してください（.claude/settings.json の hooks.PreToolUse の登録も）。"
    }
    $settingsPath = Join-Path $TargetRoot '.claude/settings.json'
    if ((Test-Path -LiteralPath $settingsPath) -and ((Get-Content -LiteralPath $settingsPath -Raw) -match 'ExpectationGuard\.ps1')) {
        Write-Warning "段 1 は使わなくなった。$settingsPath の hooks.PreToolUse から ExpectationGuard.ps1 の登録を消してください。"
    }

    Write-Host ''
    Write-Host '  導入先で行うこと（人が行う）:'
    Write-Host "    1. $rel/rules.psd1 を確かめる（既定はテストが <Webプロジェクト名>.Tests/ の NUnit。違うなら Paths を合わせる）"
    Write-Host '    2. git config core.hooksPath .githooks（段 2 を有効にする。人ごとの設定）'
    Write-Host '    3. git add --chmod=+x .githooks/commit-msg（実行属性。Linux・macOS の sh で要る）'
    Write-Host "    4. 判定の用例を回す: $testsWin"
    Write-Host '    5. 既に検出器があるリポジトリ（入れ直しを含む）では、この変更自体が「仕組みの変更」になる。コミットにトレーラー Expectation-Change: <理由> を付ける'
    Write-Host '       （写しの中身が同じでも、印の行の版が変わるだけで止まる。理由には版の変化と、中身が変わったかどうかを書く）'
}

# ---- 品質の羅針盤（-IncludeQualityGuard と一緒。#21） ----
#   QUALITY.common.md・QUALITY.procedures.md は配布物（目録で管理）。QUALITY.md は導入先が持つ（無いときだけ見本を置き、目録には載せない）。
#   QUALITY.procedures.md は CLAUDE.md の @ に入れない（毎回は要らない手順。QUALITY.common.md が指したときに読む）。
function Install-QualityCompass {
    $common = Join-Path $CompassSource 'QUALITY.common.md'
    $procedures = Join-Path $CompassSource 'QUALITY.procedures.md'
    $sample = Join-Path $CompassSource 'QUALITY.sample.md'
    if (-not (Test-Path $common) -or -not (Test-Path $procedures) -or -not (Test-Path $sample)) {
        throw "品質の羅針盤の原本が見つかりません: $CompassSource"
    }
    Write-ManagedText -Rel 'QUALITY.common.md' -Content ("$GeneratedMarker`n" + [System.IO.File]::ReadAllText($common)) -Source 'src/compass/QUALITY.common.md'
    Write-ManagedText -Rel 'QUALITY.procedures.md' -Content ("$GeneratedMarker`n" + [System.IO.File]::ReadAllText($procedures)) -Source 'src/compass/QUALITY.procedures.md'

    $local = Join-Path $TargetRoot 'QUALITY.md'
    if (Test-Path -LiteralPath $local) {
        Write-Host '  そのまま（導入先が持つ）: QUALITY.md'
        Write-Host '    見本の変更は、エージェントが src/compass/INSTALL.md 4 の手順で取り込む'
        if (-not (Select-String -LiteralPath $local -Pattern 'QUALITY\.common\.md' -Quiet)) {
            Write-Warning 'QUALITY.md が QUALITY.common.md を参照していません（前から持つ QUALITY.md）。共通と固有に分けるのは、エージェントが src/compass/INSTALL.md 3 の手順で行う（1 回だけ）。'
        }
    }
    elseif ($PSCmdlet.ShouldProcess($local, '見本を置く')) {
        $text = [System.IO.File]::ReadAllText($sample) -replace "`r`n", "`n"
        [System.IO.File]::WriteAllText($local, $text, (New-Object System.Text.UTF8Encoding($false)))
        Write-Host '  書き込み（見本。以後は導入先が持つ）: QUALITY.md'
        Write-Host '    TODO を埋めるのは、エージェントが src/compass/INSTALL.md 2 の手順で行う（調べて、人に聞く）'
    }
}

# ---- 実行 ----

if (-not (Test-Path $InstructionsSource)) {
    throw @"
アセットの原本が見つかりません: $InstructionsSource
このインストーラはアセット・リポジトリ（OpenTouryoCodingAgentAssets）の install/ 内から実行してください。
install.ps1 だけを他所へコピーしても、隣接する src/instructions・src/skills を読めないため動きません。
導入先は -TargetRoot で指定します（既定はカレントディレクトリ）:
  <アセット>\install\install.ps1 -Product claude -TargetRoot <導入先リポジトリ>
"@
}

if (-not $Product -and -not $IncludeQualityGuard) {
    throw '-Product を指定してください（-IncludeQualityGuard だけのときは省けます）。'
}

if ($SkillsOnly -and -not $Product) {
    throw '-SkillsOnly には -Product を指定してください（スキルの置き場所を決めるため）。'
}
if ($SkillsOnly -and ($IncludeTutorial -or $IncludeQualityGuard)) {
    throw '-SkillsOnly は -IncludeTutorial・-IncludeQualityGuard と併せて使えません（別々に流してください）。'
}
if ($Skill -and $ExcludeSkill) {
    throw '-Skill と -ExcludeSkill は併せて使えません。'
}

$TargetRoot = (Resolve-Path $TargetRoot).Path

$script:manifest = Read-Manifest
$script:assetRevision = Get-AssetRevision
$script:assetDirty = $false
$script:assetSkipped = @()
$script:assetCount = @{ written = 0; same = 0 }

function Complete-Manifest {
    Write-Host ''
    Write-Host '目録:'
    # 導入先で消したファイル（除外に回したスキルなど）の行は落とす（無いファイルは、次に書くときに新しく書くだけなので、記録は要らない）。
    #   -WhatIf では書く予定のファイルもまだ無いので、落とさない。
    foreach ($k in @([string[]]$script:manifest.files.Keys | Where-Object { -not $WhatIfPreference })) {
        if (-not (Test-Path -LiteralPath (Join-Path $TargetRoot $k))) {
            $script:manifest.files.Remove($k)
            Write-Host "  目録から落とす（導入先に無い）: $k"
        }
    }
    Save-Manifest
    Write-Host ("  書いた {0}・同じ {1}・飛ばした {2}" -f $script:assetCount.written, $script:assetCount.same, @($script:assetSkipped).Count)
    if (@($script:assetSkipped).Count -gt 0) {
        Write-Warning ("飛ばしたファイル（導入先で手を入れた、または記録が無い）が {0} 件あります。原本の変更を取り込むには、エージェントに install/INSTALL.md の手順を頼む（上書きしてよければ -Force）。" -f @($script:assetSkipped).Count)
    }
}

# 検出器と品質の羅針盤だけを写す（-Product を省いたとき）
if (-not $Product) {
    Write-Host "インストール先: $TargetRoot"
    Write-Host ''
    Write-Host '期待値の変更の検出器:'
    Install-QualityGuard
    Write-Host ''
    Write-Host '品質の羅針盤:'
    Install-QualityCompass
    Complete-Manifest
    Write-Host ''
    Write-Host '完了しました。'
    return
}

$skills = Resolve-Skills -Requested $Skill
# UTF-8 で読む（PS 5.1 の Get-Content 既定 ANSI だと AGENTS.md の日本語が文字化けする）。
$instructionsBody = [System.IO.File]::ReadAllText($InstructionsSource)

Write-Host "インストール先: $TargetRoot"
Write-Host "対象プロダクト: $($Product -join ', ')"
Write-Host "対象スキル: $($skills.Name -join ', ')"
Write-Host ''

# スキルだけを入れる（-SkillsOnly）。導入先のインストラクション・役の定義・.gitignore には触れない。
if ($SkillsOnly) {
    foreach ($p in $Product) {
        Write-Host "プロダクト: $p（スキルのみ）"
        Install-Skills -DestinationRel $SkillDestinations[$p] -Skills $skills
    }
    Complete-Manifest
    Write-Host ''
    Write-Host '完了しました。'
    return
}

# AGENTS.md は全プロダクト共通の原本としてルートに配置する。
Write-Host 'インストラクション (共通):'
$agentsMd = "$GeneratedMarker`n$instructionsBody"
Write-ManagedText -Rel 'AGENTS.md' -Content $agentsMd -Source 'src/instructions/AGENTS.md'
foreach ($extra in $InstructionsExtraSources) {
    $extraBody = [System.IO.File]::ReadAllText($extra)
    $leaf = Split-Path -Leaf $extra
    Write-ManagedText -Rel $leaf -Content "$GeneratedMarker`n$extraBody" -Source "src/instructions/$leaf"
}
Add-GitIgnoreLine -Line $DashboardFile -Comment '作業の見える化のダッシュボード（主のセッションが書き続ける。OpenTouryoCodingAgentAssets#19）'

# チュートリアル一式（opt-in・プロダクト非依存）。src/docs 配下の全ファイルを、
# 相対パスを保ったまま導入先の docs/ 配下へ配置する。
# docs/spec・docs/plan は利用者の作業ディレクトリなので、生成マーカーは埋め込まず、
# 既存ファイルは上書きしない（Write-AssetFile が -Force 指定時のみ上書きする）。
if ($IncludeTutorial) {
    Write-Host ''
    Write-Host 'チュートリアル (opt-in):'
    if (-not (Test-Path $DocsSource)) {
        Write-Warning "チュートリアル原本ディレクトリが見つかりません: $DocsSource"
    }
    else {
        # Resolve-Path で区切りを正規化してから相対パスを切り出す。
        $docsRoot = (Resolve-Path $DocsSource).Path
        $docFiles = Get-ChildItem -Path $docsRoot -Recurse -File
        if (-not $docFiles) {
            Write-Warning "チュートリアル原本が見つかりません: $docsRoot"
        }
        foreach ($f in $docFiles) {
            $relative = $f.FullName.Substring($docsRoot.Length).TrimStart('\', '/')
            $tutorialBody = [System.IO.File]::ReadAllText($f.FullName)
            $destPath = Join-Path (Join-Path $TargetRoot 'docs') $relative
            Write-AssetFile -Path $destPath -Content $tutorialBody
        }

        # 前の版の名前のファイル（OpenTouryoCodingAgentAssets#15 で名前を変えた）は消さない（利用者が直しているかもしれない）。
        # 残っていたら知らせる（同じ見本が古い名前と新しい名前の 2 つになり、どちらを読むか迷うため）。
        $renamed = [ordered]@{
            'plan/test1-setup.md'               = 'plan/cmn-setup.md'
            'plan/test1-transform.md'           = 'plan/cmn-transform.md'
            'plan/test2-mastertable.md'         = 'plan/test1-mastertable.md'
            'plan/test3-transactiontable1.md'   = 'plan/test2-transactiontable1.md'
            'plan/test4-transactiontable2.md'   = 'plan/test2-transactiontable2.md'
            'plan/test5-transactiontable3.md'   = 'plan/test2-transactiontable3.md'
            'plan/test6-testfirst.md'           = 'plan/cmn-testfirst.md'
            'plan/test6-testfirst-review.md'    = 'plan/cmn-testfirst-review.md・plan/test3-testfirst-OrdTf-review.md'
            'spec/test1-framework.md'           = 'spec/cmn-framework.md'
            'spec/test2-mastertable.md'         = 'spec/test1-mastertable.md'
            'spec/test3-transactiontable1.md'   = 'spec/test2-transactiontable1.md'
            'spec/test4-transactiontable2.md'   = 'spec/test2-transactiontable2.md'
            'spec/test5-transactiontable3.md'   = 'spec/test2-transactiontable3.md'
            'spec/test6-testfirst.md'           = 'spec/cmn-testfirst.md'
            'spec/test6-testfirst-OrdTf.md'     = 'spec/test3-testfirst-OrdTf.md'
        }
        foreach ($k in $renamed.Keys) {
            $oldPath = Join-Path (Join-Path $TargetRoot 'docs') $k
            if (Test-Path $oldPath) {
                Write-Warning "前の版の名前の見本が残っています: docs/$k（今の名前は docs/$($renamed[$k])）。直していなければ消してください。"
            }
        }
    }
}

# 期待値の変更の検出器（opt-in・プロダクト非依存。段 2・段 3。段 1 の Claude Code のフックは使わない）。
if ($IncludeQualityGuard) {
    Write-Host ''
    Write-Host '期待値の変更の検出器 (opt-in):'
    Install-QualityGuard
    Write-Host ''
    Write-Host '品質の羅針盤 (-IncludeQualityGuard と一緒):'
    Install-QualityCompass
}

foreach ($p in $Product) {
    Write-Host ''
    Write-Host "プロダクト: $p"

    switch ($p) {
        'claude' {
            # Claude Code は AGENTS.md を読まないため、@ import する CLAUDE.md を生成する。
            # Windows では symlink に管理者権限が必要なので import 方式を採る。
            # 品質の羅針盤（-IncludeQualityGuard。#21）は、どの作業にも掛かる前提なので常に読み込む。
            $compassImport = $(if ($IncludeQualityGuard) { "`n@QUALITY.common.md`n@QUALITY.md" } else { '' })
            $claudeMd = @"
$GeneratedMarker
@AGENTS.md$compassImport

## Claude Code 固有の指示

<!-- TODO: Claude Code でのみ有効にしたい指示があればここに追記する。不要なら節ごと削除してよい。 -->
"@
            Write-ManagedText -Rel 'CLAUDE.md' -Content $claudeMd -Source '(install.ps1 が生成)'

            # 役の定義（.claude/agents）。原本に生成マーカーを入れてあるので、再実行で上書きされる。
            Write-Host '  役の定義:'
            if (Test-Path $AgentsSource) {
                foreach ($a in Get-ChildItem -Path $AgentsSource -Filter '*.md' -File) {
                    $agentBody = [System.IO.File]::ReadAllText($a.FullName)
                    Write-ManagedText -Rel ".claude/agents/$($a.Name)" -Content $agentBody -Source "src/agents/$($a.Name)"
                }
            }
        }

        'copilot' {
            # Copilot は @ import 構文を持たないため、AGENTS.md の内容を複製する。
            # 原本は src/instructions/AGENTS.md 側。こちらを直接編集しないこと。
            $copilotMd = @"
$GeneratedMarker
<!-- このファイルは install.ps1 が生成した複製です。編集しないでください。 -->
<!-- 原本: OpenTouryoCodingAgentAssets/src/instructions/AGENTS.md -->

$instructionsBody
"@
            Write-ManagedText -Rel '.github/copilot-instructions.md' -Content $copilotMd -Source 'src/instructions/AGENTS.md'

            # 役の定義（.github/agents/<名前>.agent.md）。原本（Claude Code の形）から変換する。
            Write-Host '  役の定義:'
            if (Test-Path $AgentsSource) {
                foreach ($a in Get-ChildItem -Path $AgentsSource -Filter '*.md' -File) {
                    $agentBody = Convert-AgentToCopilot ([System.IO.File]::ReadAllText($a.FullName))
                    Write-ManagedText -Rel ".github/agents/$($a.BaseName).agent.md" -Content $agentBody -Source "src/agents/$($a.Name)（Copilot の形に変換）"
                }
            }
        }

        'agents' {
            # AGENTS.md は既にルートへ配置済み。追加のインストラクションは不要。
            Write-Host '  インストラクション: AGENTS.md（配置済み）'
        }
    }

    Write-Host '  スキル:'
    Install-Skills -DestinationRel $SkillDestinations[$p] -Skills $skills
}

Complete-Manifest

Write-Host ''
Write-Host '完了しました。'
