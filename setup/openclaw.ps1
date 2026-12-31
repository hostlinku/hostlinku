& {
    $ErrorActionPreference = 'Stop'
    if (Test-Path variable:PSNativeCommandUseErrorActionPreference) {
        $PSNativeCommandUseErrorActionPreference = $false
    }
    if ($PSVersionTable.PSVersion.Major -lt 6) {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    }
    if (-not (Get-Command openclaw.cmd,openclaw.exe -CommandType Application -ErrorAction SilentlyContinue)) {
        if (-not (Get-Command npm.cmd -ErrorAction SilentlyContinue)) {
            throw 'Install the latest Node.js 24 LTS with npm first.'
        }
        npm.cmd install --global --engine-strict openclaw@2026.12.20 --allow-scripts=openclaw
        if ($LASTEXITCODE -ne 0) { throw 'OpenClaw installation failed.' }
    }
    $cli = (Get-Command openclaw.cmd,openclaw.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    if (-not $cli) { throw 'Restart your terminal and try again.' }
    $versionOutput = & $cli --version
    if ($LASTEXITCODE -ne 0) { throw 'OpenClaw failed to start. Upgrade OpenClaw to 2026.12.20 or newer first.' }
    $versionText = ($versionOutput | Out-String).Trim()
    if ($versionText -notmatch '(?<!\d)(\d{4})\.(\d{1,2})\.(\d{1,2})(?!\d)') {
        throw 'Could not determine OpenClaw version. Upgrade OpenClaw to 2026.12.20 or newer first.'
    }
    $currentVersion = [version]('{0}.{1}.{2}' -f [int]$Matches[1], [int]$Matches[2], [int]$Matches[3])
    if ($currentVersion -lt [version]'2026.12.20') {
        throw 'OpenClaw 2026.12.20 or newer required. Upgrade OpenClaw before retrying.'
    }
    $redirected = $true
    try { $redirected = [Console]::IsInputRedirected } catch { $redirected = $true }
    if ($redirected) { throw 'Run this installer in an interactive PowerShell terminal.' }
    $path = 'models.providers.hostlinku'
    $url = & $cli config get "$path.baseUrl" --json
    if ($LASTEXITCODE -eq 0) {
        if (($url | ConvertFrom-Json) -cne 'https://api.hostlinku.com/v1') {
            throw 'Existing Hostlinku endpoint differs. No key requested. Check your OpenClaw configuration.'
        }
    } else {
        & $cli config set $path "{baseUrl:'https://api.hostlinku.com/v1',api:'openai-completions',models:[{id:'deepseek-v4-1-flash',name:'DeepSeek V4.1 Flash',input:['text','image'],reasoning:true,contextWindow:1048576,maxTokens:393216}]}" --expect-current-absent
        if ($LASTEXITCODE -ne 0) { throw 'Could not add Hostlinku. Check your OpenClaw version and provider configuration.' }
    }

    $enabled = & $cli config get plugins.entries.hostlinku.enabled --json
    if ($LASTEXITCODE -eq 0) {
        if ($enabled -ne 'true') { throw 'Enable the Hostlinku plugin in OpenClaw first.' }
    } else {
        # Windows Hub runs the Gateway in an isolated account. Only share the public plugin archive.
        $dir = [IO.Path]::GetTempPath()
        if ($cli -like '*\WindowsApps\openclaw.exe' -and $env:PUBLIC) {
            $publicDownloads = Join-Path $env:PUBLIC 'Downloads'
            if (Test-Path -LiteralPath $publicDownloads -PathType Container) { $dir = $publicDownloads }
        }
        $archive = Join-Path $dir ("hostlinku-" + [guid]::NewGuid() + ".tgz")
        try {
            Invoke-WebRequest -UseBasicParsing 'https://setup.hostlinku.com/openclaw-hostlinku.tgz' -OutFile $archive
            & $cli plugins install $archive
            if ($LASTEXITCODE -ne 0) { throw 'OpenClaw did not install the Hostlinku plugin.' }
        } finally {
            Remove-Item -LiteralPath $archive -ErrorAction SilentlyContinue
        }
    }
    & $cli config get auth.profiles.hostlinku:manual.mode --json | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Host 'Enter your Hostlinku API key at the OpenClaw prompt.'
        & $cli models auth paste-api-key --provider hostlinku
        if ($LASTEXITCODE -ne 0) { throw 'OpenClaw did not finish authentication.' }
    }
    & $cli config get agents.defaults.model --json | Out-Null
    if ($LASTEXITCODE -ne 0) {
        & $cli config set agents.defaults.model 'hostlinku/deepseek-v4-1-flash' --expect-current-absent
        if ($LASTEXITCODE -ne 0) { throw 'Could not set the initial model. Select hostlinku/deepseek-v4-1-flash in OpenClaw.' }
    }
    Write-Output 'Refresh OpenClaw. Model: hostlinku/deepseek-v4-1-flash'
}
