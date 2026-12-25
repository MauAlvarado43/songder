@echo off
rem Usage: bin\keystore.bat. Creates the Play Store upload key (once).
cd /d "%~dp0.."
if exist android\key.properties ( echo android\key.properties already exists. Not overwriting it. & exit /b 1 )
set /p KS_PASS=Key password (at least 6 characters): 
keytool -genkeypair -keystore android\upload-keystore.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000 -storepass:env KS_PASS -keypass:env KS_PASS -dname "CN=Songder"
if %ERRORLEVEL% neq 0 exit /b 1
(
echo storePassword=%KS_PASS%
echo keyPassword=%KS_PASS%
echo keyAlias=upload
echo storeFile=upload-keystore.jks
) > android\key.properties
echo Done. Back up android\upload-keystore.jks and android\key.properties outside the repo.
