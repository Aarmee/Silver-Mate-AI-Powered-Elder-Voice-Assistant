# schedule_daily_report.ps1
# Run this ONCE as Administrator to create a Windows Task that:
# 1. Starts the backend at 9:55 PM daily (if not already running)
# 2. The backend's APScheduler fires the report at 10:00 PM
# 3. Stops the backend at 10:15 PM (after emails are sent)

$backendPath = Split-Path -Parent $MyInvocation.MyCommand.Path
$pythonPath  = Join-Path $backendPath "venv\Scripts\python.exe"
$uvicornPath = Join-Path $backendPath "venv\Scripts\uvicorn.exe"

Write-Host "Setting up daily report task..." -ForegroundColor Cyan
Write-Host "Backend path: $backendPath"

# ── Task 1: Start backend at 9:55 PM ─────────────────────────────────────────
$startAction  = New-ScheduledTaskAction `
    -Execute $uvicornPath `
    -Argument "main:app --host 0.0.0.0 --port 8000" `
    -WorkingDirectory $backendPath

$startTrigger = New-ScheduledTaskTrigger -Daily -At "21:55"

$settings = New-ScheduledTaskSettingsSet `
    -ExecutionTimeLimit (New-TimeSpan -Minutes 30) `
    -MultipleInstances IgnoreNew

Register-ScheduledTask `
    -TaskName "SilverMate-StartBackend" `
    -Action $startAction `
    -Trigger $startTrigger `
    -Settings $settings `
    -Description "Start SilverMate backend at 9:55 PM for daily report" `
    -RunLevel Highest `
    -Force

Write-Host "✅ Task 'SilverMate-StartBackend' created — runs at 9:55 PM daily" -ForegroundColor Green
Write-Host ""
Write-Host "The backend will start at 9:55 PM, send reports at 10:00 PM, and you can stop it manually after." -ForegroundColor Yellow
Write-Host ""
Write-Host "To remove this task later, run:" -ForegroundColor Gray
Write-Host "  Unregister-ScheduledTask -TaskName 'SilverMate-StartBackend' -Confirm:`$false" -ForegroundColor Gray
