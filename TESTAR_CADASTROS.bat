@echo off
setlocal EnableExtensions
cd /d "%~dp0"
if not exist "build_logs" mkdir "build_logs"
set "LOG=build_logs\validacao_cadastros.log"
echo Meu Oficio - teste rapido de cadastros > "%LOG%"

where flutter >nul 2>&1
if errorlevel 1 (
  echo [FALHOU] Flutter nao foi encontrado no PATH.
  echo Flutter ausente no PATH >> "%LOG%"
  goto :finish
)

echo.
echo ==========================================
echo   MEU OFICIO - TESTAR CADASTROS
echo ==========================================
echo.
echo Verificando testes de cliente e servico...
call flutter test test/form_navigation_test.dart --reporter expanded >> "%LOG%" 2>&1
if errorlevel 1 goto :failed

echo.
echo [OK] Testes de cadastro aprovados.
echo Agora execute BUILDAR.bat para gerar o APK.
goto :finish

:failed
echo.
echo [FALHOU] Veja build_logs\validacao_cadastros.log:
powershell -NoProfile -Command "Get-Content '%LOG%' -Encoding utf8 -Tail 95" 2>nul

:finish
echo.
echo Pressione uma tecla para fechar.
pause >nul
endlocal
