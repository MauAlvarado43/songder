@echo off
rem Usage: bin\clean.bat. dist\ is kept.
cd /d "%~dp0.."
where flutter >nul 2>nul || ( echo Flutter not found on PATH. & exit /b 1 )
call flutter clean
echo Clean. dist\ was kept.
