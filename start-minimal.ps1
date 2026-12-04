$ErrorActionPreference = 'Stop'
Push-Location (Join-Path $PSScriptRoot 'opentelemetry-demo')
try {
    if (-not (Test-Path -LiteralPath '.env.override')) {
        New-Item -ItemType File -Path '.env.override' | Out-Null
    }
    docker info --format '{{.ServerVersion}}' 2>$null
    if ($LASTEXITCODE -ne 0) {
        docker desktop start
        if ($LASTEXITCODE -ne 0) { throw 'Could not start Docker Desktop.' }
    }
    docker compose --parallel 1 --env-file .env --env-file .env.override -f compose.yaml -f compose.observability.yaml -f compose.extras.yaml up --detach --no-build --wait --wait-timeout 300
    if ($LASTEXITCODE -ne 0) { throw 'Demo startup failed. Check Docker Desktop and container logs.' }
    Write-Host 'Shop: http://localhost:8080/'
    Write-Host 'Flags: http://localhost:8080/feature/'
    Write-Host 'Traces: http://localhost:8080/jaeger/ui/'
    Write-Host 'Grafana: http://localhost:8080/grafana/'
} finally { Pop-Location }
