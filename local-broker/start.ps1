$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    New-Item -ItemType Directory -Path data -Force | Out-Null
    $brokerCommand = Get-Command mosquitto -ErrorAction SilentlyContinue
    $brokerExecutable = if ($brokerCommand) { $brokerCommand.Source } else { 'C:\Program Files\mosquitto\mosquitto.exe' }
    if (!(Test-Path -LiteralPath $brokerExecutable)) { throw 'Install Eclipse Mosquitto first. See README.md.' }
    & $brokerExecutable -c mosquitto.conf -v
    if ($LASTEXITCODE -ne 0) { throw 'Mosquitto failed to start. Check whether another broker already uses port 1883.' }
} finally { Pop-Location }
