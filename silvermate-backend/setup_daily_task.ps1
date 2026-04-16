# setup_daily_task.ps1
# Run ONCE as Administrator to schedule daily 10 PM reports
# This runs send_daily_reports.py directly — no backend needed

$backendPath = Split-Path -Parent $MyInvocation.MyCommand.Path
$pythonExe   = Join-Path $backendPath "venv\Scripts\python.exe"
$scriptPath  = Join-Path $backendPath "send_daily_reports.py"

Write-Host "SilverMate Daily Report Scheduler Setup" -ForegroundColor Cyan
Write-Host "Backend path: $backendPath"
Write-Host "Python: $pythonExe"
Write-Host "Script: $scriptPath"
Write-Host ""

# Verify files exist
if (-not (Test-Path $pythonExe)) {
    Write-Host "❌ Python not found at: $pythonExe" -ForegroundColor Red
    Write-Host "   Make sure venv is created: python -m venv venv" -ForegroundColor Yellow
    exit 1
}

if (-not (Test-Path $scriptPath)) {
    Write-Host "❌ Script not found at: $scriptPath" -ForegroundColor Red
    exit 1
}

# Create scheduled task
$action  = New-ScheduledTaskAction `
    -Execute $pythonExe `
    -Argument "`"$scriptPath`"" `
    -WorkingDirectory $backendPath

$trigger = New-ScheduledTaskTrigger -Daily -At "22:00"

$settings = New-ScheduledTaskSettingsSet `
    -ExecutionTimeLimit (New-TimeSpan -Minutes 15) `
    -MultipleInstances IgnoreNew

Register-ScheduledTask `
    -TaskName "SilverMate-DailyReport" `
    -Action $action `
    -Trigger $trigger `
    -Settings $settings `
    -Description "SilverMate: Send daily health reports to caregivers at 10 PM" `
    -RunLevel Highest `
    -Force

Write-Host ""
Write-Host "✅ Task created successfully!" -ForegroundColor Green
Write-Host "   Name: SilverMate-DailyReport" -ForegroundColor Green
Write-Host "   Runs: Every day at 10:00 PM" -ForegroundColor Green
Write-Host "   Script: $scriptPath" -ForegroundColor Green
Write-Host ""
Write-Host "To test it now (without waiting for 10 PM):" -ForegroundColor Yellow
Write-Host "  Start-ScheduledTask -TaskName 'SilverMate-DailyReport'" -ForegroundColor White
Write-Host ""
Write-Host "To remove it:" -ForegroundColor Gray
Write-Host "  Unregister-ScheduledTask -TaskName 'SilverMate-DailyReport' -Confirm:`$false" -ForegroundColor Gray
