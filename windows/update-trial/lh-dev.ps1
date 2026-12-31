param(
    [Parameter(Mandatory=$true)][ValidateSet('status','create','enter','words','confirm','send','messages','restart','check','install-update','backup','uninstall','install','restore','log')][string]$Action,
    [string]$Code, [string]$Text, [string]$Installer, [string]$From
)
$ErrorActionPreference = 'Stop'
$app = Join-Path $env:LOCALAPPDATA 'Programs\LittleHeartsDeveloper\LittleHeartsDeveloper.exe'
$dir = Split-Path $app
$data = Join-Path $env:LOCALAPPDATA 'LittleHeartsDeveloper'
function Processes {
    @(Get-Process -Name LittleHeartsDeveloper -ErrorAction SilentlyContinue | Where-Object {
        try { $_.Path -and [string]::Equals($_.Path, $app, [StringComparison]::OrdinalIgnoreCase) } catch { $false }
    })
}
function Wait-For($test, [string]$reason, [int]$seconds = 30) {
    $end = [DateTime]::UtcNow.AddSeconds($seconds)
    do { $result = & $test; if ($result) { return $result }; Start-Sleep -Milliseconds 250 } while ([DateTime]::UtcNow -lt $end)
    throw "Timed out: $reason"
}
function Stop-Developer {
    $ps = @(Processes)
    foreach ($p in $ps) { Stop-Process -Id $p.Id }
    if ($ps.Count) { Wait-For { @(Processes).Count -eq 0 } 'Developer app did not stop' | Out-Null }
}
function Start-Developer {
    if (-not (Test-Path -LiteralPath $app -PathType Leaf)) { throw 'Developer app is not installed at the expected path.' }
    if (-not @(Processes).Count) { $env:LITTLEHEARTS_OPEN = '1'; Start-Process -FilePath $app | Out-Null }
    Wait-For { @(Processes).Count -gt 0 } 'Developer app did not start' | Out-Null
}
function Backup {
    Stop-Developer
    if (-not (Test-Path -LiteralPath $data -PathType Container)) { throw 'Developer data folder does not exist.' }
    $dest = $data + '-backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fffffff') + '-' + [guid]::NewGuid().ToString('N')
    if (Test-Path -LiteralPath $dest) { throw 'Backup path already exists.' }
    Copy-Item -LiteralPath $data -Destination $dest -Recurse
    Write-Host "Backup: $dest"
}
function Version {
    if (Test-Path -LiteralPath $app -PathType Leaf) { return ([Diagnostics.FileVersionInfo]::GetVersionInfo($app).ProductVersion -split '\+')[0] }
    return 'not installed'
}
function Init-UI {
    Add-Type -AssemblyName UIAutomationClient
    Add-Type -AssemblyName UIAutomationTypes
    $script:root = [Windows.Automation.AutomationElement]::RootElement
    $script:pidList = @(Processes | ForEach-Object { $_.Id })
    if (-not $script:pidList.Count) { throw 'Developer app is not running.' }
}
function Find-UI([string]$kind, [string]$value, $type = $null) {
    $property = if ($kind -eq 'id') { [Windows.Automation.AutomationElement]::AutomationIdProperty } else { [Windows.Automation.AutomationElement]::NameProperty }
    foreach ($id in $script:pidList) {
        $conditions = @((New-Object Windows.Automation.PropertyCondition([Windows.Automation.AutomationElement]::ProcessIdProperty, $id)), (New-Object Windows.Automation.PropertyCondition($property, $value)))
        if ($type) { $conditions += New-Object Windows.Automation.PropertyCondition([Windows.Automation.AutomationElement]::ControlTypeProperty, $type) }
        $item = $script:root.FindFirst([Windows.Automation.TreeScope]::Descendants, (New-Object Windows.Automation.AndCondition(,$conditions)))
        if ($item) { return $item }
    }
    return $null
}
function Need-UI([string]$kind, [string]$value, [int]$seconds = 30, $type = $null) {
    Wait-For { Find-UI $kind $value $type } "control '$value' not found" $seconds
}
function Pattern($element, $pattern, [string]$name) {
    $found = $null
    if (-not $element.TryGetCurrentPattern($pattern, [ref]$found)) { throw "Control '$($element.Current.Name)' offers no $name pattern." }
    return $found
}
function Invoke-UI($element) { (Pattern $element ([Windows.Automation.InvokePattern]::Pattern) 'Invoke').Invoke() }
function Value-UI($element, [string]$value) { (Pattern $element ([Windows.Automation.ValuePattern]::Pattern) 'Value').SetValue($value) }
function Read-UI([string]$id) { $e = Find-UI 'id' $id; if ($e) { return $e.Current.Name }; return '' }
function Open-Panel {
    if ((Find-UI 'name' 'Settings') -or (Find-UI 'name' 'Create code') -or (Find-UI 'name' 'About you') -or (Find-UI 'name' 'Confirm pair') -or (Find-UI 'name' 'Six character code') -or (Find-UI 'id' 'PairingCodeText')) { return }
    # Starting the exe again asks the running copy to show its panel.
    Start-Process -FilePath $app | Out-Null
    Wait-For { (Find-UI 'name' 'Settings') -or (Find-UI 'name' 'Create code') -or (Find-UI 'name' 'About you') -or (Find-UI 'name' 'Confirm pair') -or (Find-UI 'name' 'Six character code') -or (Find-UI 'id' 'PairingCodeText') } 'Developer panel did not open' | Out-Null
}
function Check-Update {
    if (-not (Find-UI 'id' 'SettingsScroller')) { Open-Panel; Invoke-UI (Need-UI 'name' 'Settings') }
    $check = Find-UI 'name' 'Check for updates'
    if (-not $check) {
        $about = Need-UI 'name' 'About' 30 ([Windows.Automation.ControlType]::Button)
        (Pattern $about ([Windows.Automation.ExpandCollapsePattern]::Pattern) 'ExpandCollapse').Expand()
        $check = Need-UI 'name' 'Check for updates'
    }
    Invoke-UI $check
    $status = Wait-For { $s = Read-UI 'UpdateStatus'; if ($s -and $s -ne 'Checking...') { $s } } 'update check did not finish' 60
    Write-Host "Update: $status"
    if ($status -eq "Couldn't check for updates") { throw $status }
}
try {
    if ($Action -eq 'status' -and -not @(Processes).Count) {
        Write-Host "Version: $(Version)"
        Write-Host 'Running: no'
        Write-Host 'View: unavailable'
        exit 0
    }
    switch ($Action) {
        'backup' { Backup }
        'restore' {
            if (-not $From) { throw 'Supply -From with a backup folder.' }
            $source = (Resolve-Path -LiteralPath $From).Path
            $parent = [IO.Path]::GetFullPath((Split-Path $source -Parent))
            if (-not [string]::Equals($parent, [IO.Path]::GetFullPath($env:LOCALAPPDATA), [StringComparison]::OrdinalIgnoreCase) -or (Split-Path $source -Leaf) -notlike 'LittleHeartsDeveloper-backup-*' -or -not (Test-Path -LiteralPath $source -PathType Container)) { throw 'Choose a Developer backup folder beside the data folder.' }
            Stop-Developer
            if (Test-Path -LiteralPath $data) { $aside = $data + '-previous-' + [guid]::NewGuid().ToString('N'); Move-Item -LiteralPath $data -Destination $aside; Write-Host "Previous data: $aside" }
            Copy-Item -LiteralPath $source -Destination $data -Recurse
            Write-Host 'Developer data restored.'
        }
        'log' { $log = Join-Path $data 'default\app.log'; if (-not (Test-Path -LiteralPath $log)) { throw 'Developer app log not found.' }; Get-Content -LiteralPath $log -Tail 20 }
        'restart' { Stop-Developer; Start-Developer; Write-Host "Running. Version: $(Version)" }
        'install' {
            if (-not $Installer -or (Split-Path $Installer -Leaf) -notmatch '^LittleHeartsDeveloper-Setup-.*\.exe$') { throw 'Supply -Installer with a LittleHeartsDeveloper-Setup-*.exe file.' }
            $path = (Resolve-Path -LiteralPath $Installer).Path
            $p = Start-Process -FilePath $path -ArgumentList '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -Wait -PassThru
            if ($p.ExitCode -ne 0) { throw "Installer failed: $($p.ExitCode)" }
            Start-Developer; Write-Host "Installed: $(Version)"
        }
        'uninstall' {
            $others = @(Get-Process -Name LittleHeartsDeveloper -ErrorAction SilentlyContinue | Where-Object { try { -not $_.Path -or -not [string]::Equals($_.Path, $app, [StringComparison]::OrdinalIgnoreCase) } catch { $true } })
            if ($others.Count) { throw 'Another Developer-named process exists; the uninstaller uses taskkill by name. Stop that copy yourself first.' }
            $uninstaller = Join-Path $dir 'unins000.exe'
            if (-not (Test-Path -LiteralPath $uninstaller -PathType Leaf)) { throw 'Developer uninstaller not found.' }
            Backup
            $p = Start-Process -FilePath $uninstaller -ArgumentList '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -Wait -PassThru
            if ($p.ExitCode -ne 0) { throw "Uninstaller failed: $($p.ExitCode)" }
            Write-Host 'Uninstalled. Silent uninstall keeps pairing but removes messages and partner profile.'
        }
        default {
            Init-UI
            if ($Action -notin @('check','install-update')) { Open-Panel }
            switch ($Action) {
                'status' {
                    Write-Host "Version: $(Version)"; Write-Host 'Running: yes'
                    $view = if (Find-UI 'name' 'About you') { 'about you (press Skip)' } elseif (Find-UI 'id' 'PartnerNameText') { 'paired' } elseif (Find-UI 'name' 'Confirm pair') { 'confirm pair' } elseif (Find-UI 'id' 'PairingCodeText') { 'your code' } elseif (Find-UI 'name' 'Six character code') { 'enter code' } elseif (Find-UI 'name' 'Create code') { 'unpaired' } else { 'unknown' }
                    Write-Host "View: $view"
                    if ($view -eq 'paired') { Write-Host "Partner: $(Read-UI 'PartnerNameText')"; Write-Host "Presence: $(Read-UI 'PresenceText')" }
                }
                'create' { Invoke-UI (Need-UI 'name' 'Create code'); $item = Need-UI 'id' 'PairingCodeText'; Wait-For { Read-UI 'PairingCodeText' } 'pairing code is empty' | Out-Null; Write-Host "Code: $($item.Current.Name)"; Write-Host "Expiry: $(Read-UI 'ExpiryText')" }
                'enter' {
                    if ($Code -notmatch '^[A-Za-z0-9]{3}-[A-Za-z0-9]{3}$') { throw 'Supply -Code in XXX-XXX form.' }
                    if (-not (Find-UI 'name' 'Six character code')) { Invoke-UI (Need-UI 'name' 'Enter code' 30 ([Windows.Automation.ControlType]::Button)) }
                    Value-UI (Need-UI 'name' 'Six character code') ($Code -replace '-', '')
                    $connect = Need-UI 'name' 'Connect'; Wait-For { $connect.Current.IsEnabled } 'Connect is not enabled' | Out-Null; Invoke-UI $connect
                    Wait-For { (Find-UI 'name' 'Waiting…') -or (Find-UI 'name' 'Confirm pair') } 'pairing did not advance' | Out-Null; Write-Host 'Code submitted.'
                }
                'words' {
                    $prompt = Need-UI 'name' 'Ask your partner: do these emoji match?'
                    $walker = [Windows.Automation.TreeWalker]::ControlViewWalker
                    $emoji = $walker.GetNextSibling($prompt)
                    if (-not $emoji -or -not $emoji.Current.Name) { throw 'Emoji text is not exposed as the next UI Automation sibling.' }
                    Write-Host "Emoji: $($emoji.Current.Name)"
                }
                'confirm' { $button = Need-UI 'name' 'Confirm pair' 30 ([Windows.Automation.ControlType]::Button); Invoke-UI $button; Wait-For { -not $button.Current.IsEnabled -or (Find-UI 'id' 'PartnerNameText') } 'confirmation did not advance' | Out-Null; Write-Host 'Confirmation sent.' }
                'send' {
                    if (-not $Text) { throw 'Supply -Text with a test message.' }
                    Value-UI (Need-UI 'id' 'ComposerTextBox') $Text
                    $send = Need-UI 'name' 'Send'; Wait-For { $send.Current.IsEnabled } 'Send is not enabled' | Out-Null; Invoke-UI $send
                    $status = Wait-For { $s = Read-UI 'OutgoingStatusText'; if ((Read-UI 'SentMessageText') -eq $Text -and $s -in @('Sent','Holding your message',"Couldn't send")) { $s } } 'message status did not arrive' 60
                    Write-Host "Status: $status"; if ($status -eq "Couldn't send") { throw $status }
                }
                'messages' { Write-Host "Received: $(Read-UI 'MessageText')"; Write-Host "Sent: $(Read-UI 'SentMessageText')"; Write-Host "Sent status: $(Read-UI 'OutgoingStatusText')"; Write-Host 'Received status: not shown by app.' }
                'check' { Check-Update }
                'install-update' {
                    Check-Update; $button = Need-UI 'name' 'Install update' 10; $oldIds = @($script:pidList); Invoke-UI $button
                    Wait-For { if (-not @(Processes | Where-Object { $_.Id -in $oldIds }).Count) { return $true }; $s = Read-UI 'UpdateStatus'; if ($s -eq "Couldn't install update") { throw $s } } 'update did not stop the app' 180 | Out-Null
                    Wait-For { @(Processes | Where-Object { $_.Id -notin $oldIds }).Count -gt 0 } 'updated app did not return' 180 | Out-Null
                    Write-Host "Version: $(Version)"
                }
            }
        }
    }
} catch { [Console]::Error.WriteLine($_.Exception.Message); exit 1 }
