param(
    [ValidateSet('off', '10%', '25%', '50%', '75%', '90%', '100%')]
    [string]$Rate = '100%'
)
$ErrorActionPreference = 'Stop'
$endpoint = 'http://localhost:8080/feature/api'
$config = Invoke-RestMethod "$endpoint/read"
$config.flags.paymentFailure.defaultVariant = $Rate
$body = @{ data = $config } | ConvertTo-Json -Depth 100
Invoke-RestMethod "$endpoint/write" -Method Post -ContentType 'application/json' -Body $body | Out-Null
Start-Sleep -Seconds 2
$actual = (Invoke-RestMethod "$endpoint/read").flags.paymentFailure.defaultVariant
if ($actual -ne $Rate) { throw "Flag update failed: expected $Rate, got $actual" }
Write-Host "paymentFailure = $actual"
