@echo off
setlocal
cd /d "%~dp0"

where.exe node >nul 2>&1
if errorlevel 1 (
    echo Install Node.js 22.13 or newer, then open this launcher again.
    pause
    exit /b 1
)

echo Keep this window open while using SmartPath.
echo Open http://127.0.0.1:3000/ after the server starts.
echo.
node server.js
set "smartpath_exit=%errorlevel%"
echo.
if not "%smartpath_exit%"=="0" echo Check the error above. If the database is unreachable, start MySQL in XAMPP and try again.
pause
exit /b %smartpath_exit%
