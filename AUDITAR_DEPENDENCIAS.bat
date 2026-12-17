@echo off
setlocal EnableExtensions
cd /d "%~dp0"
call flutter pub get --enforce-lockfile
if errorlevel 1 exit /b 1
call dart scripts\auditar_dependencias.dart
endlocal & exit /b %errorlevel%
