& {
    $ErrorActionPreference = 'Stop'
    if (-not (Get-Command pi.cmd,pi.exe -CommandType Application -ErrorAction SilentlyContinue)) {
        if (-not (Get-Command npm.cmd -ErrorAction SilentlyContinue)) { throw 'Install Node.js 22.19+ with npm first.' }
        npm.cmd install --global --engine-strict --ignore-scripts '@earendil-works/pi-coding-agent@1.11.0'
        if ($LASTEXITCODE -ne 0) { throw 'Pi installation failed.' }
    }
    $cli = (Get-Command pi.cmd,pi.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    if (-not $cli) { throw 'Pi missing from PATH. Restart your terminal and try again.' }
    $version = & $cli --version
    if ($LASTEXITCODE -ne 0 -or $version -notmatch '^1\.(\d+)\.' -or [int]$Matches[1] -lt 11) {
        throw 'Pi coding agent 1.11 or later in the 1.x series required.'
    }
    $agent = if ($env:PI_CODING_AGENT_DIR) { $env:PI_CODING_AGENT_DIR } else { Join-Path $HOME '.pi/agent' }
    $dir = Join-Path $agent 'extensions'
    $file = Join-Path $dir 'hostlinku.ts'
    $extension = @'
export default function (pi) {
  pi.registerProvider("hostlinku", {
    name: "Hostlinku",
    baseUrl: "https://api.hostlinku.com/v1",
    api: "openai-completions",
    apiKey: "$HOSTLINKU_API_KEY",
    models: [{
      type: "chat", id: "deepseek-v4-1-flash", name: "DeepSeek V4.1 Flash",
      reasoning: true, input: ["text", "image"], contextWindow: 1048576, maxTokens: 393216,
      cost: { input: 0.15, output: 0.6, cacheRead: 0.003, cacheWrite: 0 }
    }]
  })
}
'@
    [void][IO.Directory]::CreateDirectory($dir)
    if (Test-Path -LiteralPath $file) {
        if (((Get-Item -LiteralPath $file -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            [IO.File]::ReadAllText($file).Replace("`r", '').TrimEnd() -cne $extension.Replace("`r", '')) {
            throw "Existing Pi extension left unchanged: $file"
        }
    } else {
        $stream = [IO.File]::Open($file, [IO.FileMode]::CreateNew)
        try {
            $bytes = [Text.Encoding]::UTF8.GetBytes($extension + "`n")
            $stream.Write($bytes, 0, $bytes.Length)
        } finally { $stream.Dispose() }
    }
    Write-Output 'Open or restart Pi. Use /login > Hostlinku to enter your API key, then /model.'
}
