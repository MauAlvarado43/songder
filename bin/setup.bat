@echo off
rem Usage: bin\setup.bat
cd /d "%~dp0.."
where flutter >nul 2>nul || ( echo Flutter not found on PATH. & exit /b 1 )
call flutter --version
call flutter pub get
if %ERRORLEVEL% neq 0 ( echo flutter pub get failed. & exit /b 1 )
echo Done.
