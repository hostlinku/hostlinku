& {
    $ErrorActionPreference = 'Stop'
    if (-not (Get-Command codex.cmd,codex.exe -CommandType Application -ErrorAction SilentlyContinue)) {
        if (-not (Get-Command npm.cmd -ErrorAction SilentlyContinue)) { throw 'Install Node.js with npm first.' }
        npm.cmd install --global '@openai/codex@0.170.0'
        if ($LASTEXITCODE -ne 0) { throw 'Codex installation failed.' }
    }
    $cli = (Get-Command codex.cmd,codex.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    if (-not $cli) { throw 'Codex missing from PATH. Restart your terminal and retry.' }
    $version = & $cli --version
    if ($LASTEXITCODE -ne 0 -or $version -notmatch '^codex-cli (\d+\.\d+\.\d+)' -or [version]$Matches[1] -lt [version]'0.134.0') {
        throw 'Upgrade Codex CLI to 0.134.0 or newer first.'
    }
    $dir = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
    $file = Join-Path $dir 'hostlinku.config.toml'
    $profileText = @'
model = "gpt-6-3-astra"
model_provider = "hostlinku"

[model_providers.hostlinku]
name = "Hostlinku"
base_url = "https://api.hostlinku.com/v1"
env_key = "HOSTLINKU_API_KEY"
wire_api = "responses"
'@
    $profileText = $profileText.Replace("`r`n", "`n")
    [void][IO.Directory]::CreateDirectory($dir)
    $item = Get-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
    if ($item) {
        if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            [IO.File]::ReadAllText($file).TrimEnd().Replace("`r`n", "`n") -cne $profileText) {
            throw "Existing profile left unchanged: $file"
        }
    } else {
        $stream = [IO.File]::Open($file, 'CreateNew', 'Write')
        try {
            $bytes = [Text.Encoding]::UTF8.GetBytes($profileText + "`n")
            $stream.Write($bytes, 0, $bytes.Length)
        } finally { $stream.Dispose() }
    }
    Write-Output 'Set HOSTLINKU_API_KEY in your environment. Run: codex --profile hostlinku'
}
