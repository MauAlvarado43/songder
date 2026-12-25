@echo off
rem Usage: bin\run.bat [flutter run options]
cd /d "%~dp0.."
where flutter >nul 2>nul || ( echo Flutter not found on PATH. & exit /b 1 )
call flutter run %*
