@echo off
setlocal EnableExtensions
cd /d "%~dp0"
if not exist "scripts\validar_android.bat" (
  echo [ERRO] Pacote incompleto: scripts\validar_android.bat nao encontrado.
  echo Extraia todos os arquivos do ZIP em uma pasta antes de executar.
  echo.
  pause
  exit /b 1
)
call "scripts\validar_android.bat"
endlocal & exit /b %errorlevel%
