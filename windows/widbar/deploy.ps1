# Build a loose developer layout without Visual Studio. Registration is optional.
param([switch]$Pull, [switch]$NoRegister, [switch]$Reinstall)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if ($Pull) {
    git pull --ff-only
    if ($LASTEXITCODE) { throw 'Could not get the latest code.' }
}
if (-not $NoRegister) {
    $developerMode = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock' -Name AllowDevelopmentWithoutDevLicense -ErrorAction SilentlyContinue).AllowDevelopmentWithoutDevLicense
    if ($developerMode -ne 1) { throw 'Turn on Developer Mode in Windows Settings before registering the widget.' }
}
$publicIdentity = $env:LITTLEHEARTS_PUBLIC -eq '1'
$identityProperty = if ($publicIdentity) { 'true' } else { 'false' }
$packageIdentity = if ($publicIdentity) { 'LittleHearts.WidBarWidget' } else { 'LittleHeartsDeveloper.WidBarWidget' }
$processName = if ($publicIdentity) { 'WidBarWidget1.ExtensionApp' } else { 'LittleHeartsDeveloper.WidBar' }
$packageDir = Join-Path $PSScriptRoot 'WidBarWidget1 (Package)'
$layoutName = if ($publicIdentity) { 'Layout' } else { 'Layout.Developer' }
$layout = Join-Path $packageDir "bin\x64\$layoutName"
$staging = "$layout.new"
$publish = Join-Path $PSScriptRoot 'WidBarWidget1.ExtensionApp\bin\widbar-publish'
$project = Join-Path $PSScriptRoot 'WidBarWidget1.ExtensionApp\WidBarWidget1.ExtensionApp.csproj'
& dotnet publish $project -c Release -r win-x64 --self-contained true -o $publish -p:Platform=x64 "-p:LittleHeartsPublicIdentity=$identityProperty"
if ($LASTEXITCODE) { throw 'Widget publish failed.' }
if (Test-Path -LiteralPath $staging) { Remove-Item -LiteralPath $staging -Recurse -Force }
New-Item -ItemType Directory -Path $staging -Force | Out-Null
# The packaging project places the entry point project under this directory.
$payload = Join-Path $staging 'WidBarWidget1.ExtensionApp'
Copy-Item -LiteralPath $publish -Destination $payload -Recurse
# Publish leaves out the compiled XAML of an app with no package of its own; take it from the build output.
$built = Join-Path $PSScriptRoot 'WidBarWidget1.ExtensionApp\bin\x64\Release\net10.0-windows10.0.19041.0\win-x64'
Get-ChildItem -LiteralPath $built -Filter *.xbf | Copy-Item -Destination $payload
Copy-Item -LiteralPath (Join-Path $built "$processName.pri") -Destination $payload
# The icon fonts are looked up from the package root.
Copy-Item -LiteralPath (Join-Path $publish 'FluentIcons.WinUI') -Destination (Join-Path $staging 'FluentIcons.WinUI') -Recurse
Copy-Item -LiteralPath (Join-Path $packageDir 'Images') -Destination (Join-Path $staging 'Images') -Recurse
New-Item -ItemType Directory -Path (Join-Path $staging 'Public') | Out-Null
$plugin = Join-Path $PSScriptRoot 'WidBarWidget1.ExtensionApp\obj\widbar\plugin.json'
if (-not (Test-Path -LiteralPath $plugin)) { throw 'WidBar SDK did not generate obj\widbar\plugin.json.' }
Copy-Item -LiteralPath $plugin -Destination (Join-Path $staging 'Public\plugin.json')
$manifestName = if ($publicIdentity) { 'Package.Public.appxmanifest' } else { 'Package.appxmanifest' }
[xml]$manifest = Get-Content -LiteralPath (Join-Path $packageDir $manifestName) -Raw
$ns = New-Object System.Xml.XmlNamespaceManager($manifest.NameTable)
$ns.AddNamespace('f', 'http://schemas.microsoft.com/appx/manifest/foundation/windows10')
$manifest.Package.Identity.SetAttribute('ProcessorArchitecture', 'x64')
$manifest.SelectSingleNode('/f:Package/f:Resources/f:Resource', $ns).SetAttribute('Language', 'en-us')
$app = $manifest.SelectSingleNode('/f:Package/f:Applications/f:Application', $ns)
$app.SetAttribute('Executable', "WidBarWidget1.ExtensionApp\$processName.exe")
$app.SetAttribute('EntryPoint', 'Windows.FullTrustApplication')
$dependency = $manifest.CreateElement('PackageDependency', $ns.LookupNamespace('f'))
$dependency.SetAttribute('Name', 'Microsoft.WindowsAppRuntime.2')
$dependency.SetAttribute('Publisher', 'CN=Microsoft Corporation, O=Microsoft Corporation, L=Redmond, S=Washington, C=US')
$dependency.SetAttribute('MinVersion', '2.6.4.0')
[void]$manifest.SelectSingleNode('/f:Package/f:Dependencies', $ns).AppendChild($dependency)
$manifest.Save((Join-Path $staging 'AppxManifest.xml'))
# Qualifier-named Images require a package resource index. Published XAML PRI files
# stay alongside the executable; generate the package's own resource index here.
# The Windows SDK if installed, else the copy NuGet restored with the Windows App SDK.
$makepri = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\*\x64\makepri.exe", "$env:USERPROFILE\.nuget\packages\microsoft.windows.sdk.buildtools\*\bin\*\x64\makepri.exe" -ErrorAction SilentlyContinue | Sort-Object { [version]$_.Directory.Parent.Name } | Select-Object -Last 1
if (-not $makepri) { throw 'Windows SDK makepri.exe is required to index the widget images.' }
$config = Join-Path $staging 'priconfig.xml'
& $makepri.FullName createconfig /cf $config /dq en-US /o
if ($LASTEXITCODE) { throw 'Could not create the resource index configuration.' }
& $makepri.FullName new /pr $staging /cf $config /mn (Join-Path $staging 'AppxManifest.xml') /of (Join-Path $staging 'resources.pri') /o
if ($LASTEXITCODE) { throw 'Could not create resources.pri.' }
Remove-Item -LiteralPath $config -Force
if ($NoRegister) { Write-Host "Layout ready: $staging"; return }
$installed = Get-AppxPackage $packageIdentity
# Windows refuses to re-register a changed manifest under the same version, so remove the old one first.
$oldManifest = Join-Path $layout 'AppxManifest.xml'
$changed = (Test-Path -LiteralPath $oldManifest) -and (Get-FileHash $oldManifest).Hash -ne (Get-FileHash (Join-Path $staging 'AppxManifest.xml')).Hash
# The failed attempt may already have copied the new manifest, so -Reinstall forces the removal.
if ($installed -and ($installed.InstallLocation -ne $layout -or $changed -or $Reinstall)) { $installed | Remove-AppxPackage }
for ($try = 1; ; $try++) {
    Get-Process $processName -ErrorAction SilentlyContinue | Stop-Process -Force
    robocopy $staging $layout /MIR /R:2 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -lt 8) { break }
    if ($try -ge 5) { throw 'Could not replace the widget files. Try again.' }
}
Add-AppxPackage -Register (Join-Path $layout 'AppxManifest.xml') -ForceApplicationShutdown -ForceUpdateFromAnyVersion
Remove-Item -LiteralPath $staging -Recurse -Force
Get-AppxPackage $packageIdentity | Select-Object Name, Version, Status
Write-Host 'Done. WidBar picks up the new build on its own.'
