$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
$copies = @{
    'firmware/include/secrets.example.h' = 'firmware/include/secrets.h'
    'firmware/include/aws_certs.example.h' = 'firmware/include/aws_certs.h'
    'app/lib/config/app_defaults.example.dart' = 'app/lib/config/app_defaults.dart'
}
foreach ($source in $copies.Keys) {
    $destination = Join-Path $projectRoot $copies[$source]
    if (!(Test-Path -LiteralPath $destination)) {
        Copy-Item -LiteralPath (Join-Path $projectRoot $source) -Destination $destination
        Write-Output "Created $($copies[$source]); customize it before connecting."
    }
}
