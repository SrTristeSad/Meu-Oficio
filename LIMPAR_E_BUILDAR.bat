@echo off
setlocal EnableExtensions
cd /d "%~dp0"
set "LIMPAR_BUILD=1"
call "BUILDAR.bat"
endlocal & exit /b %errorlevel%
