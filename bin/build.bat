@echo off
rem Usage: bin\build.bat [apk^|bundle] [--minor^|--major^|--keep]
cd /d "%~dp0.."
where flutter >nul 2>nul || ( echo Flutter not found on PATH. & exit /b 1 )
dart bin\scripts\build.dart %*
if %ERRORLEVEL% neq 0 exit /b 1
