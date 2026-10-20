param(
    [Parameter(Mandatory = $true)]
    [string] $LogPath
)

# Execute Flutter via cmd.exe to resolve flutter.bat and capture its real exit code.
$ErrorActionPreference = 'Stop'
try {
    $absoluteLog = [System.IO.Path]::GetFullPath($LogPath)
    $workingDirectory = (Get-Location).Path
    $command = 'call flutter build apk --debug >> "' + $absoluteLog + '" 2>&1'
    $process = Start-Process -FilePath $env:ComSpec -ArgumentList @('/d', '/c', $command) -WorkingDirectory $workingDirectory -NoNewWindow -PassThru
    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    $previousLine = ''
    while (-not $process.WaitForExit(15000)) {
        $elapsed = $stopwatch.Elapsed.ToString('mm\:ss')
        $lastLine = Get-Content -LiteralPath $absoluteLog -Tail 1 -ErrorAction SilentlyContinue
        if ($lastLine -and $lastLine -ne $previousLine) {
            Write-Host ('[Gradle {0}] {1}' -f $elapsed, $lastLine)
            $previousLine = $lastLine
        } else {
            Write-Host ('[AGUARDE {0}] Gradle ainda esta compilando. Nao feche a janela.' -f $elapsed)
        }
    }
    $process.Refresh()
    $elapsed = $stopwatch.Elapsed.ToString('mm\:ss')
    Write-Host ('[Gradle {0}] Processo finalizado, codigo {1}.' -f $elapsed, $process.ExitCode)
    exit $process.ExitCode
} catch {
    Write-Host ('[ERRO] Falha ao acompanhar compilacao: {0}' -f $_.Exception.Message)
    exit 1
}
