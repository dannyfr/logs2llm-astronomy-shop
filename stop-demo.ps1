$ErrorActionPreference = 'Stop'
Push-Location (Join-Path $PSScriptRoot 'opentelemetry-demo')
try {
    docker compose --env-file .env --env-file .env.override -f compose.yaml -f compose.observability.yaml -f compose.extras.yaml down
    if ($LASTEXITCODE -ne 0) { throw 'Could not stop the demo.' }
} finally { Pop-Location }
