$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
Push-Location $projectRoot
try {
    New-Item -ItemType Directory -Force -Path tools/bin | Out-Null
    & g++ -std=c++11 -Wall -Wextra -Werror -Ifirmware/include -Ifirmware/src firmware/test/state_machines.cpp firmware/src/gate.cpp firmware/src/door.cpp firmware/src/lamp.cpp firmware/src/servo_motion.cpp -o tools/bin/state-machines.exe
    if ($LASTEXITCODE -ne 0) { throw 'Native test compilation failed' }
    & ./tools/bin/state-machines.exe
    if ($LASTEXITCODE -ne 0) { throw 'Firmware state machine tests failed' }
} finally { Pop-Location }
