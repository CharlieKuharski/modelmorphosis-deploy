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
function Verify-Studio([string]$version) {
    $address = Compose $version @('port','web','8080')
    $null = Invoke-RestMethod "http://$address/health/live" -TimeoutSec 10
    if ((Invoke-RestMethod "http://$address/installed-version.json" -TimeoutSec 10).version -ne $version) {
        throw 'Studio version check failed.'
    }
}
function Save-Version([string]$version) {
    $text = (Get-Content .env -Raw) -replace '(?m)^MM_VERSION=[^\r\n]*', "MM_VERSION=$version"
    [IO.File]::WriteAllText((Join-Path $state '.env.new'), $text)
    [IO.File]::Replace((Join-Path $state '.env.new'),(Join-Path $state '.env'),(Join-Path $state '.env.previous'))
}
function Restore-Studio {
    $old = Get-Content rollback.version
    Compose $old @('-f','rollback.yaml','up','-d','--pull','never','--wait','--wait-timeout','180')
    Verify-Studio $old
    Save-Version $old
    Move-Item rollback.yaml restored.yaml -Force
}
try {
    $lock = [IO.File]::Open((Join-Path $state 'launcher.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
    if (!(Test-Path .env)) {
        Copy-Item "$PSScriptRoot\compose.yaml" .
        Copy-Item "$PSScriptRoot\version.env" .env
    }
    $settings = Get-Content .env
    $current = ($settings | Where-Object { $_ -match '^MM_VERSION=' }) -replace '^MM_VERSION=', ''
    if (Test-Path rollback.yaml) {
        Restore-Studio
    } elseif ($Update) {
        $snapshot = @('services:')
        foreach ($service in 'trainer','hermes','api','worker','web') {
            $id = Compose $current @('ps','-q',$service)
            if (!$id) { throw "Cannot capture running service $service." }
            $container = docker inspect $id | ConvertFrom-Json
            if ($LASTEXITCODE -ne 0 -or !$container.Image) { throw "Cannot inspect $service." }
            $pin = "modelmorphosis-rollback/${service}:previous"
            docker image tag $container.Image $pin
            if ($LASTEXITCODE -ne 0) { throw "Cannot preserve $service." }
            $snapshot += "  ${service}:"
            $snapshot += "    image: $pin"
            if ($service -eq 'web') {
                $current = ($container.Config.Env | Where-Object { $_ -match '^MM_VERSION=' }) -replace '^MM_VERSION=', ''
                if (!$current) { throw 'Cannot determine running version.' }
            }
        }
        $tag = (Invoke-RestMethod 'https://api.github.com/repos/CharlieKuharski/modelmorphosis-deploy/releases/latest').tag_name
        if ($tag -notmatch '^v(\d+\.\d+\.\d+)$') { throw 'No stable release is available.' }
        $next = $Matches[1]
        if (([Version]$next -lt [Version](($current -split '-')[0])) -or $current -eq $next) { return }
        if ([Windows.Forms.MessageBox]::Show("Stop ModelMorphosis and download $next now? Running jobs may be interrupted.", 'ModelMorphosis', 'YesNo') -ne 'Yes') { return }
        $current | Set-Content -Encoding ASCII rollback.version
        $snapshot | Set-Content -Encoding ASCII rollback.tmp
        Move-Item rollback.tmp rollback.yaml
        try {
            Compose $current @('stop')
            Compose $next @('pull')
            Compose $next @('up','-d','--pull','never','--wait','--wait-timeout','180')
            Verify-Studio $next
            Save-Version $next
            Move-Item rollback.yaml previous.yaml -Force
        } catch {
            Restore-Studio
            throw "Update failed. Restored ModelMorphosis $current. $_"
        }
        if (Test-Path restored.yaml) { Move-Item restored.yaml restored.previous -Force }
        return
    } elseif (Test-Path restored.yaml) {
        Compose $current @('-f','restored.yaml','up','-d','--pull','never','--wait','--wait-timeout','180')
    } else { Compose $current @('up','-d','--wait','--wait-timeout','180') }
    Start-Process 'http://localhost:15174'
} catch {
    [Windows.Forms.MessageBox]::Show($_.Exception.Message, 'ModelMorphosis') | Out-Null
    exit 1
} finally { if ($lock) { $lock.Dispose() } }
