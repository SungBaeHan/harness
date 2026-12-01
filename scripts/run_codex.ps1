[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[A-Z][A-Z0-9]*(?:-[A-Za-z0-9]+)*-[0-9]+$')]
    [string]$TicketId,

    [Parameter(Mandatory = $true)]
    [ValidateSet('kickoff', 'implement')]
    [string]$Mode,

    [string]$SessionId,

    [Parameter(Mandatory = $true)]
    [string]$PromptFile
)

$ErrorActionPreference = 'Stop'
$utf8ConsoleEncoding = New-Object System.Text.UTF8Encoding($false)
[Console]::InputEncoding = $utf8ConsoleEncoding
[Console]::OutputEncoding = $utf8ConsoleEncoding
$OutputEncoding = [Console]::OutputEncoding

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$statusDirectory = Join-Path $repoRoot '.claude-status'
$donePath = Join-Path $statusDirectory "$TicketId.$Mode.done"
New-Item -ItemType Directory -Path $statusDirectory -Force | Out-Null
Remove-Item -LiteralPath $donePath -Force -ErrorAction SilentlyContinue

function Write-CodexDone {
    param([int]$ExitCode)

    [pscustomobject]@{
        ticket = $TicketId
        stage = $Mode
        exitCode = $ExitCode
        conclusion = $null
        finishedAt = (Get-Date).ToUniversalTime().ToString('o')
    } | ConvertTo-Json -Compress | Set-Content -LiteralPath $donePath -Encoding utf8
}

function Stop-Codex {
    param([string]$Reason)

    Write-Host "[$TicketId] Codex $Mode failed: $Reason"
    Write-CodexDone -ExitCode 1
    exit 1
}

# 어떤 실패 경로에서도 .done 이 남도록 throw 대신 Stop-Codex 를 쓴다
$promptPath = Resolve-Path -LiteralPath $PromptFile -ErrorAction SilentlyContinue
if ($null -eq $promptPath) {
    Stop-Codex "Prompt file not found: $PromptFile"
}
$codex = Get-Command 'codex.cmd' -ErrorAction SilentlyContinue
if ($null -eq $codex) {
    $codex = Get-Command 'codex' -ErrorAction SilentlyContinue
}

if ($null -eq $codex) {
    Stop-Codex 'codex CLI를 찾지 못했습니다.'
}

if ($Mode -eq 'implement' -and [string]::IsNullOrWhiteSpace($SessionId)) {
    Stop-Codex 'implement 모드에는 -SessionId가 필요합니다.'
}

$prompt = [System.IO.File]::ReadAllText($promptPath, [System.Text.Encoding]::UTF8)
if ([string]::IsNullOrWhiteSpace($prompt)) {
    Stop-Codex "Prompt file is empty: $promptPath"
}

if ($Mode -eq 'kickoff') {
    $codexArguments = @('exec', '-s', 'read-only', '-')
}
else {
    $codexArguments = @(
        'exec', 'resume',
        '-c', 'sandbox_mode="workspace-write"',
        '-c', 'approval_policy="never"',
        '-c', 'sandbox_workspace_write.network_access=true',
        $SessionId,
        '-'
    )
}

Write-Host "[$TicketId] Codex $Mode 시작"
$prompt | & $codex.Source @codexArguments
$codexExitCode = $LASTEXITCODE
if ($codexExitCode -ne 0) {
    Write-CodexDone -ExitCode $codexExitCode
    exit $codexExitCode
}

if ($Mode -ne 'implement') {
    Write-CodexDone -ExitCode 0
    exit 0
}

$reportPath = Join-Path $repoRoot "docs\analysis\$TicketId`_report.md"
if (-not (Test-Path -LiteralPath $reportPath)) {
    Stop-Codex "Codex implement가 성공했지만 리포트가 없습니다: $reportPath"
}

Write-Host "[$TicketId] Codex 구현 완료. 헤드리스 Claude 리뷰 요청 시작"
& (Join-Path $PSScriptRoot 'request_review.ps1') $TicketId
$reviewExitCode = $LASTEXITCODE
Write-CodexDone -ExitCode $reviewExitCode
exit $reviewExitCode
