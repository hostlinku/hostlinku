& {
    $ErrorActionPreference = 'Stop'
    if (-not (Get-Command claude.exe,claude.cmd -CommandType Application -ErrorAction SilentlyContinue)) {
        if (-not (Get-Command npm.cmd -ErrorAction SilentlyContinue)) { throw 'Install Node.js with npm first.' }
        npm.cmd install --global '@anthropic-ai/claude-code@2.1.318' '--allow-scripts=@anthropic-ai/claude-code'
        if ($LASTEXITCODE -ne 0) { throw 'Claude Code installation failed.' }
    }
    $cli = (Get-Command claude.exe,claude.cmd -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    if (-not $cli) { throw 'Claude Code missing from PATH. Restart your terminal and retry.' }
    & $cli --version
    if ($LASTEXITCODE -ne 0) { throw 'Claude Code failed to start.' }
    $dir = Join-Path $HOME '.hostlinku'
    $file = Join-Path $dir 'claude-hostlinku.cmd'
    $launcher = @'
@echo off
setlocal EnableDelayedExpansion
if not defined HOSTLINKU_API_KEY (
  echo Set HOSTLINKU_API_KEY before launching Claude Code. 1>&2
  exit /b 1
)
set "ANTHROPIC_AUTH_TOKEN=!HOSTLINKU_API_KEY!"
setlocal DisableDelayedExpansion
set "NoDefaultCurrentDirectoryInExePath=1"
set "ANTHROPIC_API_KEY="
set "CLAUDE_CODE_OAUTH_TOKEN="
set "CLAUDE_CODE_USE_BEDROCK="
set "CLAUDE_CODE_USE_VERTEX="
set "CLAUDE_CODE_USE_FOUNDRY="
set "ANTHROPIC_BASE_URL=https://api.hostlinku.com"
set "ANTHROPIC_DEFAULT_OPUS_MODEL=claude-opus-5-5"
set "ANTHROPIC_DEFAULT_SONNET_MODEL=claude-sonnet-5-5"
set "ANTHROPIC_DEFAULT_HAIKU_MODEL=claude-haiku-5-5"
call claude --setting-sources "" --model sonnet %*
'@
    $launcher = $launcher -replace '\r?\n', "`r`n"
    [void][IO.Directory]::CreateDirectory($dir)
    $item = Get-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
    if ($item) {
        if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            [IO.File]::ReadAllText($file).TrimEnd() -cne $launcher) {
            throw "Existing launcher left unchanged: $file"
        }
    } else {
        $stream = [IO.File]::Open($file, 'CreateNew', 'Write')
        try {
            $bytes = [Text.Encoding]::ASCII.GetBytes($launcher + "`r`n")
            $stream.Write($bytes, 0, $bytes.Length)
        } finally { $stream.Dispose() }
    }
    Write-Output 'Set HOSTLINKU_API_KEY in your environment. Run: & "$HOME\.hostlinku\claude-hostlinku.cmd"'
}
