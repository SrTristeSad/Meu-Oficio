@echo off
setlocal EnableExtensions
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\gerar_aab.ps1"
set "RESULT=%errorlevel%"
if not "%RESULT%"=="0" echo [ERRO] AAB nao validado. Consulte build_logs\publicacao_android.log.
endlocal & exit /b %RESULT%
