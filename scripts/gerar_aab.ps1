# Runs locally; does not upload to Play Console and does not generate keys.
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')
New-Item -ItemType Directory -Force -Path 'build_logs' | Out-Null
$log = Join-Path (Get-Location).Path 'build_logs/publicacao_android.log'
Set-Content -LiteralPath $log -Value 'Meu Oficio - preparacao AAB release'

function Run-Step([string]$Command, [string[]]$Arguments) {
    Write-Host ("[INFO] {0}" -f $Command)
    # cmd/Flutter .bat and native executables report failures via LASTEXITCODE.
    $previousPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        & $Command @Arguments 2>&1 | Tee-Object -FilePath $log -Append
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $previousPreference
    }
    if ($code -ne 0) { throw "$Command falhou (codigo $code)." }
}

try {
    Get-Command flutter -ErrorAction Stop | Out-Null
    $signer = Get-Command jarsigner -ErrorAction SilentlyContinue
    if (-not $signer -and $env:JAVA_HOME) {
        $candidate = Join-Path $env:JAVA_HOME 'bin/jarsigner.exe'
        if (Test-Path -LiteralPath $candidate) { $signer = Get-Command $candidate }
    }
    if (-not $signer) { throw 'Configure JAVA_HOME ou PATH para um JDK com jarsigner.' }
    if (-not (Test-Path -LiteralPath 'android/key.properties' -PathType Leaf)) {
        throw 'Copie android/key.properties.example para android/key.properties e configure sua chave de upload.'
    }
    if (-not (Test-Path -LiteralPath 'android/app/build.gradle.kts' -PathType Leaf)) {
        throw 'Arquivos Android ausentes. Baixe o repositorio completo.'
    }

    Run-Step 'flutter' @('pub', 'get', '--enforce-lockfile')
    Run-Step 'flutter' @('analyze', '--no-fatal-infos')
    Run-Step 'flutter' @('test', '--no-pub', '--reporter', 'expanded')

    $bundle = 'build/app/outputs/bundle/release/app-release.aab'
    # A stale file cannot be mistaken for the result of the new build.
    if (Test-Path -LiteralPath $bundle) { Remove-Item -LiteralPath $bundle }
    $buildArgs = @('build', 'appbundle', '--release', '--no-pub')
    if ($env:GOOGLE_WEB_CLIENT_ID) {
        $buildArgs += "--dart-define=GOOGLE_WEB_CLIENT_ID=$($env:GOOGLE_WEB_CLIENT_ID)"
    }
    Run-Step 'flutter' $buildArgs
    if (-not (Test-Path -LiteralPath $bundle -PathType Leaf)) { throw 'AAB release nao encontrado.' }
    Run-Step $signer.Source @('-verify', $bundle)
    # jarsigner can exit successfully for unsigned archives; require metadata too.
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [System.IO.Compression.ZipFile]::OpenRead((Resolve-Path $bundle).Path)
    try {
        $names = @($zip.Entries | ForEach-Object { $_.FullName })
        if (-not ($names -match '^META-INF/[^/]+\.SF$') -or
            -not ($names -match '^META-INF/[^/]+\.(RSA|DSA|EC)$') -or
            $names -notcontains 'BundleConfig.pb' -or
            $names -notcontains 'base/manifest/AndroidManifest.xml') {
            throw 'Arquivo nao e um AAB assinado valido.'
        }
    } finally {
        $zip.Dispose()
    }
    $sha = (Get-FileHash -Algorithm SHA256 -LiteralPath $bundle).Hash
    Write-Host "[OK] AAB gerado e assinatura verificada: $bundle"
    Write-Host "SHA-256: $sha"
    Add-Content -LiteralPath $log -Value "[OK] $bundle SHA-256=$sha"
    Write-Host 'Ainda valide o AAB no Play Console e em aparelhos reais antes de publicar.'
    exit 0
} catch {
    $message = "[ERRO] $($_.Exception.Message)"
    Write-Host $message
    Add-Content -LiteralPath $log -Value $message
    exit 1
}
