@echo off
rem Usage: bin\release.bat [--minor^|--major]. Bumps the version, commits and pushes; GitHub publishes the release.
cd /d "%~dp0.."
where flutter >nul 2>nul || ( echo Flutter not found on PATH. & exit /b 1 )
for /f %%s in ('git status --porcelain') do ( echo The working tree has changes. Commit or stash them first. & exit /b 1 )
dart bin\scripts\build.dart --version-only %*
if %ERRORLEVEL% neq 0 exit /b 1
for /f "tokens=2 delims=: +" %%v in ('findstr /b "version:" pubspec.yaml') do set VERSION=%%v
git add pubspec.yaml lib\version.dart
git commit -q -m "chore: Release %VERSION%"
git push -q
echo == Pushed %VERSION%. GitHub is building the release.
