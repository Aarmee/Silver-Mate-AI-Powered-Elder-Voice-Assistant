@echo off
echo ========================================
echo   SILVERMATE BACKEND STARTUP
echo ========================================
echo.

cd /d "%~dp0"

echo Activating virtual environment...
call venv\Scripts\activate.bat

echo.
echo Starting backend on ALL network interfaces...
echo Backend will be accessible at:
echo   - http://localhost:8000 (from this computer)
echo   - http://10.150.209.74:8000 (from phone/other devices)
echo.
echo Press Ctrl+C to stop the server
echo ========================================
echo.

uvicorn main:app --reload --host 0.0.0.0 --port 8000
