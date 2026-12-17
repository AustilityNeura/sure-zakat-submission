param([switch]$Prepare)

$ErrorActionPreference = 'Stop'

$docker = (Get-Command docker.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if (-not $docker) {
    $docker = @(
        (Join-Path $env:LOCALAPPDATA 'Programs\DockerDesktop\resources\bin\docker.exe')
        (Join-Path $env:ProgramFiles 'Docker\Docker\resources\bin\docker.exe')
    ) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}
if (-not $docker) {
    throw 'Docker with Compose is required. On Windows, install and start Docker Desktop.'
}

$composeFile = Join-Path (Split-Path -Parent $PSScriptRoot) 'compose.dev.yml'
$originalPath = $env:Path

try {
    $env:Path = (Split-Path -Parent $docker) + ';' + $originalPath
    if ($Prepare) {
        & $docker compose -f $composeFile run --rm --build app bundle exec bin/rails db:prepare
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    }

    $previewPort = if ($env:SURE_DEV_PORT) { $env:SURE_DEV_PORT } else { '5173' }
    Write-Host "Sure preview will be available at http://localhost:$previewPort"
    & $docker compose -f $composeFile up --build --watch
    exit $LASTEXITCODE
} finally {
    $env:Path = $originalPath
}
