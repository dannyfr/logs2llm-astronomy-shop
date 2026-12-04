$ErrorActionPreference = 'Stop'
$userId = 'payment-demo-' + [guid]::NewGuid().ToString()
$cart = @{ userId = $userId; item = @{ productId = '0PUK6V6EV0'; quantity = 1 } } | ConvertTo-Json
Invoke-RestMethod 'http://localhost:8080/api/cart' -Method Post -ContentType 'application/json' -Body $cart | Out-Null
$order = @{
    userId = $userId
    userCurrency = 'USD'
    email = 'demo@example.com'
    address = @{ streetAddress = '123 Demo Street'; city = 'Mountain View'; state = 'CA'; country = 'United States'; zipCode = '94043' }
    creditCard = @{ creditCardNumber = '4111111111111111'; creditCardCvv = 123; creditCardExpirationMonth = 12; creditCardExpirationYear = (Get-Date).Year + 2 }
} | ConvertTo-Json -Depth 5
try {
    $response = Invoke-WebRequest 'http://localhost:8080/api/checkout' -Method Post -ContentType 'application/json' -Body $order -UseBasicParsing
    Write-Host "Checkout HTTP $($response.StatusCode) for $userId"
    $response.Content
} catch {
    if ($null -eq $_.Exception.Response) { throw }
    Write-Host "Checkout HTTP $([int]$_.Exception.Response.StatusCode) for $userId"
    Write-Host $_.ErrorDetails.Message
}
