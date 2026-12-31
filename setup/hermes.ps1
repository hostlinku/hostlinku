& {
    $ErrorActionPreference = 'Stop'
    if ($PSVersionTable.PSVersion.Major -lt 6) {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    }
    $dir = if ($env:HERMES_HOME) { $env:HERMES_HOME } else { Join-Path $env:LOCALAPPDATA 'hermes' }
    if (-not (Get-Command hermes.exe,hermes.cmd,hermes -CommandType Application -ErrorAction SilentlyContinue) -and
        -not (Test-Path -LiteralPath (Join-Path $dir 'bin\hermes.exe')) -and
        -not (Test-Path -LiteralPath (Join-Path $dir 'bin\hermes.cmd'))) {
        # Nous Research v1.1.1. Keep model setup and background services opt-in.
        $commit = '4f19896848cf7d09d934ec99c12f1c2e6c7de6ec'
        $installer = Join-Path ([IO.Path]::GetTempPath()) "$([guid]::NewGuid()).ps1"
        try {
            Invoke-WebRequest -UseBasicParsing "https://raw.githubusercontent.com/NousResearch/hermes-agent/$commit/scripts/install.ps1" -OutFile $installer
            $shell = (Get-Process -Id $PID).Path
            if (-not $shell) { $shell = 'powershell.exe' }
            & $shell -NoProfile -ExecutionPolicy Bypass -File $installer -Commit $commit -NonInteractive -SkipBrowser -SkipComputerUse
            if ($LASTEXITCODE -ne 0) { throw 'Hermes installation failed.' }
        } finally {
            Remove-Item -LiteralPath $installer -ErrorAction SilentlyContinue
        }
    }
    Write-Output 'Open a new terminal and run: hermes model'
    Write-Output 'Select Custom endpoint, name it Hostlinku and choose OpenAI Chat Completions.'
    Write-Output 'Base URL: https://api.hostlinku.com/v1'
    Write-Output 'Enter your API key only in Hermes. Select a model, for example deepseek-v4-1-flash.'
}
