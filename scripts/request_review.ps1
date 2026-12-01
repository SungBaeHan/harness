[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidatePattern('^[A-Z][A-Z0-9]*(?:-[A-Za-z0-9]+)*-[0-9]+$')]
    [string]$TicketId,

    # 리뷰 기준 브랜치. 환경변수 HARNESS_BASE_BRANCH 로도 지정할 수 있다.
    [ValidatePattern('^[A-Za-z0-9._/-]+$')]
    [string]$BaseBranch = $(if ($env:HARNESS_BASE_BRANCH) { $env:HARNESS_BASE_BRANCH } else { 'main' }),

    [switch]$Worker,

    [switch]$Background
)

$ErrorActionPreference = 'Stop'
$utf8ConsoleEncoding = New-Object System.Text.UTF8Encoding($false)
[Console]::InputEncoding = $utf8ConsoleEncoding
[Console]::OutputEncoding = $utf8ConsoleEncoding
$OutputEncoding = [Console]::OutputEncoding

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location -LiteralPath $repoRoot
$ticketPath = Join-Path $repoRoot "docs\tickets\current\$TicketId`_*.md"
$ticket = Get-ChildItem -Path $ticketPath -File -ErrorAction SilentlyContinue | Select-Object -First 1
$reportPath = Join-Path $repoRoot "docs\analysis\$TicketId`_report.md"
$reviewPath = Join-Path $repoRoot "docs\analysis\$TicketId`_review.md"
$reviewRelativePath = "docs/analysis/$TicketId`_review.md"
$statusDirectory = Join-Path $repoRoot '.claude-status'
$donePath = Join-Path $statusDirectory "$TicketId.review.done"
$logPath = Join-Path $statusDirectory "$TicketId.review.log"

function Write-ReviewFailure {
    param([string]$Reason)

    @"
# $TicketId Review

## Conclusion
- 수정 필요

## Findings
- 헤드리스 Claude 리뷰를 완료하지 못했습니다: $Reason

## Verification Review
- 리뷰가 실행되지 않아 검토하지 못했습니다.
"@ | Set-Content -LiteralPath $reviewPath -Encoding utf8
}

function Show-ReviewNotification {
    param([string]$Title, [string]$Body)

    try {
        Add-Type -AssemblyName System.Runtime.WindowsRuntime
        $null = [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]
        $null = [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
        $toastXml = New-Object Windows.Data.Xml.Dom.XmlDocument
        $safeTitle = [System.Security.SecurityElement]::Escape($Title)
        $safeBody = [System.Security.SecurityElement]::Escape($Body)
        $toastXml.LoadXml("<toast><visual><binding template=`"ToastGeneric`"><text>$safeTitle</text><text>$safeBody</text></binding></visual></toast>")
        $toast = [Windows.UI.Notifications.ToastNotification]::new($toastXml)
        [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('Claude Review').Show($toast)
    }
    catch {
        Write-Warning "Windows notification failed: $($_.Exception.Message)"
    }
}

function Write-ReviewDone {
    param([int]$ExitCode, [string]$Conclusion)

    [pscustomobject]@{
        ticket = $TicketId
        stage = 'review'
        exitCode = $ExitCode
        conclusion = $Conclusion
        finishedAt = (Get-Date).ToUniversalTime().ToString('o')
    } | ConvertTo-Json -Compress | Set-Content -LiteralPath $donePath -Encoding utf8
}

function Write-StreamSummary {
    param([string]$Line)

    if ([string]::IsNullOrWhiteSpace($Line)) { return }
    Add-Content -LiteralPath $logPath -Value $Line -Encoding utf8
    try {
        $event = $Line | ConvertFrom-Json -ErrorAction Stop
        if ($event.type -eq 'assistant' -and $null -ne $event.message.content) {
            foreach ($content in $event.message.content) {
                if ($content.type -eq 'text' -and -not [string]::IsNullOrWhiteSpace($content.text)) {
                    Write-Host "[Claude] $($content.text)"
                }
                elseif ($content.type -eq 'tool_use') {
                    $target = if ($null -ne $content.input.file_path) { $content.input.file_path } elseif ($null -ne $content.input.path) { $content.input.path } elseif ($null -ne $content.input.command) { $content.input.command } elseif ($null -ne $content.input.id) { $content.input.id } else { '' }
                    Write-Host "[Tool] $($content.name) $target"
                }
            }
        }
        elseif ($event.type -eq 'user' -and $null -ne $event.message.content) {
            foreach ($content in $event.message.content) {
                if ($content.type -eq 'tool_result' -and $content.is_error) {
                    Write-Host "[Denied/Error] $(([string]$content.content).Substring(0, [Math]::Min(200, ([string]$content.content).Length)))"
                }
            }
        }
        elseif ($event.type -eq 'result') {
            Write-Host "[Result] turns=$($event.num_turns) $($event.subtype)"
        }
    }
    catch {
        Write-Host "[Claude] $Line"
    }
}

function Stop-Review {
    param([string]$Reason)

    Write-ReviewFailure $Reason
    Show-ReviewNotification "$TicketId review failed" $Reason
    Write-ReviewDone -ExitCode 1 -Conclusion 'failed'
    Write-Host "[$TicketId] review failed: $Reason"
    exit 1
}

New-Item -ItemType Directory -Path $statusDirectory -Force | Out-Null

if ($Background -and -not $Worker) {
    Remove-Item -LiteralPath $donePath -Force -ErrorAction SilentlyContinue
    $childArguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $PSCommandPath, '-TicketId', $TicketId, '-BaseBranch', $BaseBranch, '-Worker')
    Start-Process -FilePath 'powershell.exe' -ArgumentList $childArguments -WorkingDirectory $repoRoot -WindowStyle Hidden
    Write-Output "Background Claude review started for $TicketId. Result: $reviewPath"
    exit 0
}

# 이전 결과 정리 (이전 리뷰 결론이 이번 결과로 오인되지 않게)
Remove-Item -LiteralPath $donePath -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $reviewPath -Force -ErrorAction SilentlyContinue
Set-Content -LiteralPath $logPath -Value '' -Encoding utf8

if ($null -eq $ticket) { Stop-Review "Ticket not found: docs/tickets/current/$TicketId`_*.md" }
if (-not (Test-Path -LiteralPath $reportPath)) { Stop-Review "Implementation report not found: docs/analysis/$TicketId`_report.md" }

$claude = Get-Command 'claude.cmd' -ErrorAction SilentlyContinue
if ($null -eq $claude) { $claude = Get-Command 'claude' -ErrorAction SilentlyContinue }
if ($null -eq $claude) { Stop-Review 'claude CLI를 찾지 못했습니다.' }

$prompt = @"
당신은 구현과 독립된 코드 리뷰어입니다. 다음 파일을 읽어 $TicketId 변경을 리뷰하세요.

- 티켓: $($ticket.FullName)
- 구현 리포트: $reportPath
- 규칙: AGENTS.md, docs/WORKFLOW.md, docs/QA_AND_DONE.md
- 변경: ``git diff $BaseBranch`` (커밋 전 변경 포함)과 ``git status --short``. status에 ?? 로 보이는 새 파일은 Read로 직접 읽는다.

티켓 Scope 준수, 리포트 형식, Verification 실제 실행 근거, 보안/시크릿, 회귀 위험을 확인하세요. 필요하면 허용된 읽기 전용 검증 명령만 실행하세요.

코드, 티켓, 리포트, 설정, Git 상태, 이슈 트래커를 수정하거나 머지·커밋·푸시·배포하지 마세요. 오직 $reviewRelativePath 파일만 Write 도구로 작성하세요. 다음 형식을 지키세요.

# $TicketId Review

## Conclusion
- 통과 또는 수정 필요

## Findings
- 없으면 ``없음``, 있으면 심각도와 근거를 적는다.

## Verification Review
- 구현 리포트의 Verification 근거 검토 결과
"@

# 쓰기 허용은 Edit(경로) 형식만 동작한다 (Write(경로)는 무시됨). dontAsk 모드라 목록 밖 도구는 거부된다.
$allowedTools = @(
    'Read',
    'Glob',
    'Grep',
    "Edit($reviewRelativePath)",
    "Bash(git diff $BaseBranch)",
    "Bash(git diff $BaseBranch *)",
    'Bash(git status --short)',
    'Bash(git log *)'
    # HARNESS: 리뷰어가 실행해도 되는 테스트 명령을 프로젝트에 맞게 추가한다.
    # 예: 'Bash(pytest *)', 'Bash(npm test *)', 'Bash(./gradlew test *)', 'Bash(mvn test *)'
)

$disallowedTools = @(
    'Read(.env*)', 'Read(**/.env*)', 'Read(**/*.pem)', 'Read(**/*.key)',
    'Bash(git diff *--output*)', 'Bash(git diff *-o *)',
    'Bash(git commit *)', 'Bash(git push *)', 'Bash(git merge *)', 'Bash(git checkout *)', 'Bash(git switch *)',
    'Bash(git reset *)', 'Bash(git clean *)', 'Bash(gh *)', 'Bash(docker *)', 'Bash(kubectl *)'
)

# 프롬프트는 표준 입력으로 넘긴다. claude.cmd(배치 파일)에 여러 줄 인자를 주면 cmd.exe가 첫 줄 이후를 잘라 뒤 인자까지 사라진다.
$claudeArguments = @(
    '-p',
    '--output-format', 'stream-json',
    '--verbose',
    '--permission-mode', 'dontAsk',
    '--max-turns', '25',
    '--allowedTools'
) + $allowedTools + @('--disallowedTools') + $disallowedTools

Write-Host "[$TicketId] Claude review started. Streaming log: $logPath"
# native stderr 경고가 Stop 설정에서 예외로 바뀌지 않도록 호출 동안만 Continue
$ErrorActionPreference = 'Continue'
$prompt | & $claude.Source @claudeArguments 2>&1 | ForEach-Object { Write-StreamSummary -Line ([string]$_).TrimEnd() }
$claudeExitCode = $LASTEXITCODE
$ErrorActionPreference = 'Stop'

if ($claudeExitCode -ne 0) { Stop-Review "claude exited with code $claudeExitCode" }
if (-not (Test-Path -LiteralPath $reviewPath)) { Stop-Review 'Claude가 리뷰 결과 파일을 작성하지 않았습니다. 로그를 확인하세요.' }

$conclusion = if ((Get-Content -LiteralPath $reviewPath -Raw -Encoding utf8) -match '(?m)^- 통과\s*$') { 'passed' } else { 'needs_changes' }
Show-ReviewNotification "$TicketId review $conclusion" "Review result saved: $reviewRelativePath"
Write-ReviewDone -ExitCode 0 -Conclusion $conclusion
Write-Host "[$TicketId] review $conclusion"
exit 0
