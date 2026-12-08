param([switch]$Update)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
$state = Join-Path $env:LOCALAPPDATA 'ModelMorphosis\runtime'
New-Item -ItemType Directory -Force $state | Out-Null
Set-Location $state
function Compose([string]$version, [string[]]$arguments) {
    $env:MM_VERSION = $version
    & docker compose -p modelmorphosis -f compose.yaml @arguments
    if ($LASTEXITCODE -ne 0) { throw "Docker Compose failed ($LASTEXITCODE). Check that Docker Desktop is running in Linux container mode." }
}
try {
    $lock = [IO.File]::Open((Join-Path $state 'launcher.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
    if (!(Test-Path .env)) {
        Copy-Item "$PSScriptRoot\compose.yaml" .
        Copy-Item "$PSScriptRoot\version.env" .env
    }
    $settings = Get-Content .env
    $current = ($settings | Where-Object { $_ -match '^MM_VERSION=' }) -replace '^MM_VERSION=', ''
    if ($Update) {
        $tag = (Invoke-RestMethod 'https://api.github.com/repos/CharlieKuharski/modelmorphosis-deploy/releases/latest').tag_name
        if ($tag -notmatch '^v(\d+\.\d+\.\d+)$') { throw 'No stable release is available.' }
        $next = $Matches[1]
        if (([Version]$next -lt [Version](($current -split '-')[0])) -or $current -eq $next) { return }
        Compose $next @('pull')
        if ([Windows.Forms.MessageBox]::Show('Images are ready. Restart now? Running jobs may be interrupted.', 'ModelMorphosis', 'YesNo') -ne 'Yes') { return }
        try { Compose $next @('up','-d','--wait','--wait-timeout','180') }
        catch { Compose $current @('up','-d','--wait'); throw }
        $settings -replace '^MM_VERSION=.*', "MM_VERSION=$next" | Set-Content -Encoding ASCII .env.new
        [IO.File]::Replace((Join-Path $state '.env.new'),(Join-Path $state '.env'),(Join-Path $state '.env.previous'))
    } else { Compose $current @('up','-d','--wait','--wait-timeout','180') }
    Start-Process 'http://localhost:15174'
} catch {
    [Windows.Forms.MessageBox]::Show($_.Exception.Message, 'ModelMorphosis') | Out-Null
    exit 1
} finally { if ($lock) { $lock.Dispose() } }
