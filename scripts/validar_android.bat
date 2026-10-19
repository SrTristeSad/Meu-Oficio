@echo off
setlocal EnableExtensions
cd /d "%~dp0.."
if not exist "build_logs" mkdir "build_logs"
set "LOG=build_logs\validacao_android.log"
echo Meu Oficio - validacao local > "%LOG%"
echo.
echo =============================================
echo   MEU OFICIO - VALIDAR E GERAR APK DE TESTE
echo =============================================
echo.
where flutter >nul 2>&1
if errorlevel 1 (
  echo [ERRO] Flutter nao foi encontrado no PATH.
  echo Instale o Flutter SDK e Android Studio, depois abra novamente este arquivo.
  echo Flutter ausente no PATH >> "%LOG%"
  goto :failed
)
set "STEP=flutter doctor"
echo [1/6] Conferindo ambiente Flutter...
call flutter doctor -v >> "%LOG%" 2>&1
if errorlevel 1 (
  echo [AVISO] flutter doctor encontrou problemas; veja o relatorio.
)
set "STEP=flutter create"
echo [2/6] Gerando arquivos Android, sem sobrescrever seu codigo...
call flutter create --platforms=android --project-name meu_oficio --org com.srtriste . >> "%LOG%" 2>&1
if errorlevel 1 goto :failed
set "STEP=flutter clean"
echo [3/6] Limpando compilacoes antigas e registros de plugin...
call flutter clean >> "%LOG%" 2>&1
if errorlevel 1 goto :failed
set "STEP=flutter pub get"
echo [4/6] Baixando dependencias e atualizando plugins...
call flutter pub get >> "%LOG%" 2>&1
if errorlevel 1 goto :failed
echo [5/6] Analisando codigo e executando testes...
set "STEP=flutter analyze"
call flutter analyze >> "%LOG%" 2>&1
if errorlevel 1 goto :failed
set "STEP=flutter test"
call flutter test --reporter expanded >> "%LOG%" 2>&1
if errorlevel 1 goto :failed
echo [6/6] Compilando APK Android para depuracao...
set "STEP=flutter build apk"
call flutter build apk --debug >> "%LOG%" 2>&1
if errorlevel 1 goto :failed
echo.
echo [OK] Analise e testes aprovados, APK gerado.
echo APK: build\app\outputs\flutter-apk\app-debug.apk
echo Relatorio: %LOG%
echo [OK] Processo concluido >> "%LOG%"
goto :finish
:failed
echo.
echo [FALHOU] Etapa: %STEP%
echo O comando indicado falhou. Veja o relatorio completo.
echo Abra o relatorio para conferir o erro:
echo %LOG%
if exist "%LOG%" (
  powershell -NoProfile -Command "Get-Content '%LOG%' -Encoding utf8 -Tail 95" 2>nul
)
:finish
echo.
echo Pressione uma tecla para fechar esta janela.
pause >nul
endlocal
