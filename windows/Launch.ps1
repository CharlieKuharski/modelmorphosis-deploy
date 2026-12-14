$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
$state = Join-Path $env:LOCALAPPDATA 'ModelMorphosis\runtime'
New-Item -ItemType Directory -Force $state | Out-Null
Set-Location $state
try {
    $lock = [IO.File]::Open((Join-Path $state 'launcher.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
    if (!(Test-Path .env)) { Copy-Item "$PSScriptRoot\version.env" .env }
    if (!(Test-Path compose.yaml) -or !(Select-String -Quiet '^  updater:' compose.yaml)) {
        $next = Get-Content "$PSScriptRoot\version.env" | Where-Object { $_ -match '^MM_VERSION=' }
        $settings = (Get-Content .env -Raw) -replace '(?m)^MM_VERSION=[^\r\n]*', $next
        [IO.File]::WriteAllText((Join-Path $state '.env'), $settings)
    }
    Copy-Item "$PSScriptRoot\compose.yaml" . -Force
    $env:MM_VERSION = $null
    & docker compose -p modelmorphosis -f compose.yaml up -d --wait --wait-timeout 180
    if ($LASTEXITCODE -ne 0) { throw 'Could not start Studio. Check Docker Desktop.' }
    Start-Process 'http://localhost:15174'
} catch {
    [Windows.Forms.MessageBox]::Show($_.Exception.Message, 'ModelMorphosis') | Out-Null
    exit 1
} finally { if ($lock) { $lock.Dispose() } }
