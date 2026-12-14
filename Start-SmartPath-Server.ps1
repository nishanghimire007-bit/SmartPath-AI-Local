$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot

$logDirectory = Join-Path $PSScriptRoot 'data'
New-Item -Path $logDirectory -ItemType Directory -Force | Out-Null
$logPath = Join-Path $logDirectory 'smartpath-server.log'
if ((Test-Path -LiteralPath $logPath) -and (Get-Item -LiteralPath $logPath).Length -gt 5MB) {
    Move-Item -LiteralPath $logPath -Destination ($logPath + '.previous') -Force
}

try {
    $nodePath = (Get-Command node.exe -ErrorAction SilentlyContinue).Source
    if (-not $nodePath) {
        $runtime = Get-AppxPackage -Name 'OpenAI.CodexPrimaryRuntime*' |
            Sort-Object Version -Descending | Select-Object -First 1
        if ($runtime) {
            $candidate = Join-Path $runtime.InstallLocation 'dependencies\node\bin\node.exe'
            if (Test-Path -LiteralPath $candidate) { $nodePath = $candidate }
        }
    }
    if (-not $nodePath) { throw 'Node.js is unavailable. Install Node.js 22.13 or newer.' }

    Add-Content -LiteralPath $logPath -Value ("Starting SmartPath at " + (Get-Date -Format o))
    $server = Start-Process -FilePath $nodePath -ArgumentList 'server.js' -WorkingDirectory $PSScriptRoot `
        -WindowStyle Hidden -PassThru -RedirectStandardOutput ($logPath + '.stdout') `
        -RedirectStandardError ($logPath + '.stderr')
    $server.WaitForExit()
    Get-Content -LiteralPath ($logPath + '.stdout'),($logPath + '.stderr') |
        Add-Content -LiteralPath $logPath
    Add-Content -LiteralPath $logPath -Value ("SmartPath exited with code " + $server.ExitCode)

    # Report an unexpected clean exit as a failure so Task Scheduler can restart it.
    if ($server.ExitCode -eq 0) { exit 1 }
    exit $server.ExitCode
} catch {
    Add-Content -LiteralPath $logPath -Value $_.Exception.Message
    exit 1
}
