& {
    $ErrorActionPreference = 'Stop'
    if (Test-Path variable:PSNativeCommandUseErrorActionPreference) {
        $PSNativeCommandUseErrorActionPreference = $false
    }
    if (-not (Get-Command git.exe -ErrorAction SilentlyContinue)) { throw 'Install Git for Windows first.' }
    $cli = (Get-Command opencode.cmd,opencode.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    if (-not $cli) {
        if (-not (Get-Command npm.cmd -ErrorAction SilentlyContinue)) {
            throw 'Install Node.js with npm first.'
        }
        npm.cmd install --global '@opencode/cli@2.6.7' '--allow-scripts=@opencode/cli'
        if ($LASTEXITCODE -ne 0) {
            $prefix = if ($env:LOCALAPPDATA) { Join-Path $env:LOCALAPPDATA 'npm' } else { Join-Path $HOME '.local' }
            Write-Output "Global npm install failed. Retrying with user-level prefix: $prefix"
            npm.cmd install --global --prefix $prefix '@opencode/cli@2.6.7' '--allow-scripts=@opencode/cli'
            if ($LASTEXITCODE -ne 0) { throw 'OpenCode installation failed.' }
            $env:PATH = "$prefix;$env:PATH"
            Write-Output "For future terminal sessions, add $prefix to PATH."
        }
        $cli = (Get-Command opencode.cmd,opencode.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    }
    if (-not $cli) { throw 'OpenCode missing from PATH. Restart your terminal and try again.' }
    $version = & $cli --version
    if ($LASTEXITCODE -ne 0 -or $version -notmatch '^(opencode v)?2\.') {
        throw 'OpenCode 2 required. Upgrade OpenCode before retrying.'
    }
    & $cli plugin add 'github:hostlinku/hostlinku-opencode-starter#v0.1.4'
    if ($LASTEXITCODE -ne 0) { throw 'Hostlinku plugin installation failed.' }
    Write-Output 'Open or restart OpenCode. Use /connect > Hostlinku to enter your API key, then /models.'
}
