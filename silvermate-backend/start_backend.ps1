Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  SILVERMATE BACKEND STARTUP" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Set-Location $PSScriptRoot

Write-Host "Activating virtual environment..." -ForegroundColor Yellow
& .\venv\Scripts\Activate.ps1

Write-Host ""
Write-Host "Starting backend on ALL network interfaces..." -ForegroundColor Green
Write-Host "Backend will be accessible at:" -ForegroundColor White
Write-Host "  - http://localhost:8000 (from this computer)" -ForegroundColor White
Write-Host "  - http://10.150.209.74:8000 (from phone/other devices)" -ForegroundColor White
Write-Host ""
Write-Host "Press Ctrl+C to stop the server" -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

uvicorn main:app --reload --host 0.0.0.0 --port 8000
