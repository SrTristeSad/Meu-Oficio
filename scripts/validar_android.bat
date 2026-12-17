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
set "STEP=arquivos Android versionados"
echo [2/6] Conferindo arquivos Android versionados...
if not exist "android\app\build.gradle.kts" goto :failed
if not exist "android\gradle\wrapper\gradle-wrapper.jar" goto :failed
set "STEP=cache de compilacao"
echo [3/6] Conferindo cache de compilacao...
if /I "%LIMPAR_BUILD%"=="1" (
  echo [INFO] Limpeza completa solicitada.
  set "STEP=flutter clean"
  call flutter clean >> "%LOG%" 2>&1
  if errorlevel 1 goto :failed
) else (
  echo [INFO] Preservando cache para acelerar builds posteriores.
  echo Cache preservado; para limpar use LIMPAR_E_BUILDAR.bat. >> "%LOG%"
)
set "STEP=flutter pub get"
echo [4/6] Baixando dependencias e atualizando plugins...
call flutter pub get --enforce-lockfile >> "%LOG%" 2>&1
if errorlevel 1 goto :failed
echo [5/6] Analisando codigo e executando testes...
set "STEP=flutter analyze"
call flutter analyze --no-fatal-infos >> "%LOG%" 2>&1
if errorlevel 1 goto :failed
set "STEP=flutter test"
call flutter test --reporter expanded >> "%LOG%" 2>&1
if errorlevel 1 goto :failed
echo [6/6] Compilando APK Android para depuracao...
echo [INFO] Esta etapa pode levar 5 a 20 minutos no primeiro build.
echo [INFO] Aguardando o Gradle; vou mostrar atualizacoes periodicas.
set "STEP=flutter build apk"
powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\compilar_apk_com_progresso.ps1" -LogPath "%LOG%"
if errorlevel 1 goto :failed
if not exist "build\app\outputs\flutter-apk\app-debug.apk" (
  echo [ERRO] O comando terminou, mas nao encontrei app-debug.apk.
  echo [ERRO] Arquivo APK ausente >> "%LOG%"
  goto :failed
)
echo.
echo [OK] Analise e testes aprovados, APK gerado.
echo APK: build\app\outputs\flutter-apk\app-debug.apk
echo Relatorio: %LOG%
echo [OK] Processo concluido >> "%LOG%"
set "RESULT=0"
goto :finish
:failed
set "RESULT=1"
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
endlocal & exit /b %RESULT%
