param([switch]$Tamper, [switch]$Older, [string]$From, [string]$To, [switch]$NoInstall, [string]$Key, [string]$PublicKey)
$ErrorActionPreference = 'Stop'
if ($env:LITTLEHEARTS_PUBLIC) { throw 'Unset LITTLEHEARTS_PUBLIC before running this Developer-only test.' }
$root = Split-Path -Parent $PSScriptRoot
$app = Join-Path $env:LOCALAPPDATA 'Programs\LittleHeartsDeveloper\LittleHeartsDeveloper.exe'
$base = [version](Get-Content -LiteralPath (Join-Path $root '..\VERSION') -Raw).Trim()
$installed = $null
if (Test-Path -LiteralPath $app) {
    $installed = [version]([Diagnostics.FileVersionInfo]::GetVersionInfo($app).ProductVersion -split '\+')[0]
    if (-not $From -and $installed -gt $base) { $base = $installed }
}
foreach ($v in @($From, $To)) { if ($v -and ($v -notmatch '^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$' -or -not [version]::TryParse($v, [ref]([version]$null)))) { throw "Invalid version: $v" } }
if ($From) { $base = [version]$From }
if (-not $NoInstall -and $installed -and $installed -gt $base) { throw "Installed version $installed is above $base; refusing to downgrade." }
if ($NoInstall -and (-not $Key -or -not $PublicKey)) { throw '-NoInstall needs -Key and -PublicKey matching the installed app feed configuration.' }
if (($Key -and -not $PublicKey) -or ($PublicKey -and -not $Key)) { throw 'Supply both -Key and -PublicKey.' }
$baseText = '{0}.{1}.{2}' -f $base.Major, $base.Minor, $base.Build
$offer = if ($Older) { if ($base.Build -gt 0) { '{0}.{1}.{2}' -f $base.Major, $base.Minor, ($base.Build - 1) } elseif ($base.Minor -gt 0) { '{0}.{1}.0' -f $base.Major, ($base.Minor - 1) } elseif ($base.Major -gt 0) { '{0}.0.0' -f ($base.Major - 1) } else { throw 'Cannot offer a version below 0.0.0.' } } else { '{0}.{1}.{2}' -f $base.Major, $base.Minor, ($base.Build + 1) }
if ($To) { if ($Older) { throw 'Use -To or -Older, not both.' }; $offer = $To }
$temp = Join-Path ([IO.Path]::GetTempPath()) ('LittleHeartsUpdate-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temp | Out-Null
$listener = $null
try {
    if ($Key) { $key = (Resolve-Path -LiteralPath $Key).Path; $pub = $PublicKey }
    else {
        $key = Join-Path $temp 'key.txt'
        $pub = (& dotnet run (Join-Path $PSScriptRoot 'sign-update.cs') -- keygen $key | Select-Object -Last 1)
        if ($LASTEXITCODE -ne 0) { throw 'Key generation failed.' }
    }
    $feed = 'http://127.0.0.1:8765/update.json'
    if (-not $NoInstall) {
        & (Join-Path $root 'build-installer.ps1') -Version $baseText -UpdateFeed $feed -UpdatePublicKey $pub
        if ($LASTEXITCODE -ne 0) { throw 'Base build failed.' }
        Copy-Item -LiteralPath (Join-Path $root "dist\LittleHeartsDeveloper-Setup-$baseText.exe") -Destination (Join-Path $temp 'base.exe')
    }
    & (Join-Path $root 'build-installer.ps1') -Version $offer -UpdateFeed $feed -UpdatePublicKey $pub
    if ($LASTEXITCODE -ne 0) { throw 'Offered build failed.' }
    $served = Join-Path $temp 'feed'
    $publicFile = Join-Path $temp 'public.txt'
    [IO.File]::WriteAllText($publicFile, $pub)
    & dotnet run (Join-Path $PSScriptRoot 'sign-update.cs') -- sign $key (Join-Path $root "dist\LittleHeartsDeveloper-Setup-$offer.exe") $offer $served $publicFile
    if ($LASTEXITCODE -ne 0) { throw 'Signing failed.' }
    $installerName = "LittleHeartsDeveloper-Setup-$offer.exe"
    if ($Tamper) {
        $stream = [IO.File]::Open((Join-Path $served $installerName), 'Open', 'ReadWrite', 'None')
        try { $byte = $stream.ReadByte(); $stream.Position = 0; $stream.WriteByte($byte -bxor 1) } finally { $stream.Dispose() }
    }
    $listener = New-Object Net.HttpListener
    $listener.Prefixes.Add('http://127.0.0.1:8765/')
    $listener.Start()
    if (-not $NoInstall) {
        $install = Start-Process (Join-Path $temp 'base.exe') -ArgumentList '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -Wait -PassThru
        if ($install.ExitCode -ne 0) { throw "Base install failed: $($install.ExitCode)" }
        $env:LITTLEHEARTS_OPEN = '1'
        Start-Process $app | Out-Null
    }
    Write-Host 'In the panel, open Settings, choose Check for updates, then Install update if offered. Ctrl+C stops the feed.'
    while ($listener.IsListening) {
        $next = $listener.GetContextAsync()
        while (-not $next.Wait(500)) { } # a blocking GetContext would ignore Ctrl+C
        $context = $next.Result
        $name = $context.Request.Url.AbsolutePath.TrimStart('/')
        if ($context.Request.HttpMethod -ne 'GET' -or $name -cnotin @('update.json', 'update.json.sig', $installerName)) { $context.Response.StatusCode = 404; $context.Response.Close(); continue }
        $file = [IO.File]::OpenRead((Join-Path $served $name))
        try { $context.Response.ContentLength64 = $file.Length; $file.CopyTo($context.Response.OutputStream) } finally { $file.Dispose(); $context.Response.Close() }
    }
} finally {
    if ($listener) { $listener.Close() }
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
}
