$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$process = Get-Process -Name LittleHeartsDeveloper -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $process) {
    $app = Join-Path $env:LOCALAPPDATA 'Programs\LittleHeartsDeveloper\LittleHeartsDeveloper.exe'
    $env:LITTLEHEARTS_OPEN = '1'
    $process = Start-Process $app -PassThru
}
$root = [Windows.Automation.AutomationElement]::RootElement
function Find-Element([string]$property, [string]$value) {
    $p = if ($property -eq 'id') { [Windows.Automation.AutomationElement]::AutomationIdProperty } else { [Windows.Automation.AutomationElement]::NameProperty }
    $condition = New-Object Windows.Automation.AndCondition(
        (New-Object Windows.Automation.PropertyCondition([Windows.Automation.AutomationElement]::ProcessIdProperty, $process.Id)),
        (New-Object Windows.Automation.PropertyCondition($p, $value)))
    $root.FindFirst([Windows.Automation.TreeScope]::Descendants, $condition)
}
function Wait-Element([string]$property, [string]$value, [int]$seconds = 30) {
    $until = [DateTime]::UtcNow.AddSeconds($seconds)
    do { $item = Find-Element $property $value; if ($item) { return $item }; Start-Sleep -Milliseconds 250 } while ([DateTime]::UtcNow -lt $until)
    return $null
}
function Invoke-Element($element) {
    $pattern = $element.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern)
    $pattern.Invoke()
}
$check = Find-Element 'name' 'Check for updates'
if (-not $check -and -not (Find-Element 'id' 'SettingsScroller')) {
    $settings = Find-Element 'name' 'Settings'
    if (-not $settings) {
        $trayCondition = New-Object Windows.Automation.PropertyCondition([Windows.Automation.AutomationElement]::NameProperty, 'Little Hearts Developer')
        $tray = $root.FindFirst([Windows.Automation.TreeScope]::Descendants, $trayCondition)
        if ($tray) {
            try { Invoke-Element $tray } catch { }
        }
        $settings = Wait-Element 'name' 'Settings'
    }
    if (-not $settings) { throw 'Settings button not found. Open the Developer panel and make sure it is paired.' }
    Invoke-Element $settings
}
if (-not $check) { $check = Wait-Element 'name' 'Check for updates' 3 }
if (-not $check) {
    # The Updates card sits in the collapsed "About" section.
    $byName = New-Object Windows.Automation.AndCondition(
        (New-Object Windows.Automation.PropertyCondition([Windows.Automation.AutomationElement]::ProcessIdProperty, $process.Id)),
        (New-Object Windows.Automation.PropertyCondition([Windows.Automation.AutomationElement]::NameProperty, 'About')),
        (New-Object Windows.Automation.PropertyCondition([Windows.Automation.AutomationElement]::ControlTypeProperty, [Windows.Automation.ControlType]::Button)))
    $until = [DateTime]::UtcNow.AddSeconds(30)
    do { $about = $root.FindFirst([Windows.Automation.TreeScope]::Descendants, $byName); if (-not $about) { Start-Sleep -Milliseconds 250 } } while (-not $about -and [DateTime]::UtcNow -lt $until)
    if (-not $about) { throw 'About section not found.' }
    $about.GetCurrentPattern([Windows.Automation.ExpandCollapsePattern]::Pattern).Expand()
    $check = Wait-Element 'name' 'Check for updates'
}
if (-not $check) { throw 'Check for updates button not found.' }
Invoke-Element $check
$until = [DateTime]::UtcNow.AddSeconds(60)
do {
    Start-Sleep -Milliseconds 250
    $status = Find-Element 'id' 'UpdateStatus'
    $text = if ($status) { $status.Current.Name } else { '' }
} while ((!$text -or $text -eq 'Checking...') -and [DateTime]::UtcNow -lt $until)
Write-Host "Status: $text"
$install = Find-Element 'name' 'Install update'
if ($install) { # collapsed buttons are absent from the tree; scrolled-away ones can still be invoked
    Invoke-Element $install
    Start-Sleep -Seconds 4
    $status = Find-Element 'id' 'UpdateStatus'
    if ($status) { Write-Host "Status: $($status.Current.Name)" }
}
