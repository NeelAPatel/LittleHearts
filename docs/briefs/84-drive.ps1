param(
    [Parameter(Mandatory=$true)][ValidateSet('LittleHearts','LittleHeartsDeveloper')][string]$App,
    [Parameter(Mandatory=$true)][ValidateSet('dump','press','set','toggle','pick','settings','skip','name','unlink','unlink-confirm','unlink-cancel','clear','refresh','create','enter','confirm','send')][string]$Action,
    [string]$Name, [string]$Id, [AllowEmptyString()][string]$Text, [ValidateSet('On','Off')][string]$State
)
# Operates only on an already-running app. It never launches or terminates a process.
$ErrorActionPreference = 'Stop'
try {
    Add-Type -AssemblyName UIAutomationClient
    Add-Type -AssemblyName UIAutomationTypes
    $processes = @(Get-Process -Name $App -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -ceq $App })
    if ($processes.Count -ne 1) { throw "Expected exactly one running $App process; found $($processes.Count)." }
    $root = [Windows.Automation.AutomationElement]::RootElement
    $pidCondition = New-Object Windows.Automation.PropertyCondition([Windows.Automation.AutomationElement]::ProcessIdProperty, $processes[0].Id)
    function Elements {
        $root.FindAll([Windows.Automation.TreeScope]::Descendants, $pidCondition)
    }
    function Find-Control([string]$controlName, [string]$controlId) {
        if (-not $controlName -and -not $controlId) { throw 'Supply -Name or -Id.' }
        $matches = @(Elements | Where-Object { (-not $controlName -or $_.Current.Name -eq $controlName) -and (-not $controlId -or $_.Current.AutomationId -eq $controlId) -and -not $_.Current.IsOffscreen })
        if ($matches.Count -ne 1) { throw "Expected one visible matching control, found $($matches.Count). Use dump and specify -Id or -Name." }
        return $matches[0]
    }
    function Pattern($element, $pattern, [string]$label) {
        $value = $null
        if (-not $element.TryGetCurrentPattern($pattern, [ref]$value)) { throw "Control does not support $label." }
        return $value
    }
    function Press([string]$controlName, [string]$controlId) {
        $element = Find-Control $controlName $controlId
        if (-not $element.Current.IsEnabled) { throw 'Control is disabled.' }
        (Pattern $element ([Windows.Automation.InvokePattern]::Pattern) 'Invoke').Invoke()
    }
    function Press-UnlinkDialog([string]$buttonName) {
        $dialog = Find-Control 'Unlink partner?' ''
        $condition = New-Object Windows.Automation.PropertyCondition([Windows.Automation.AutomationElement]::NameProperty, $buttonName)
        $buttons = @($dialog.FindAll([Windows.Automation.TreeScope]::Descendants, $condition) | Where-Object { $_.Current.ControlType -eq [Windows.Automation.ControlType]::Button -and -not $_.Current.IsOffscreen })
        if ($buttons.Count -ne 1) { throw "Expected one visible '$buttonName' button in unlink dialog; found $($buttons.Count)." }
        (Pattern $buttons[0] ([Windows.Automation.InvokePattern]::Pattern) 'Invoke').Invoke()
    }
    function Set-Value([string]$controlName, [string]$controlId, [string]$value) {
        (Pattern (Find-Control $controlName $controlId) ([Windows.Automation.ValuePattern]::Pattern) 'Value').SetValue($value)
    }
    switch ($Action) {
        'dump' {
            foreach ($element in (Elements)) {
                try {
                    $c = $element.Current
                    if ($c.IsOffscreen) { continue }
                    $value = ''; $pattern = $null
                    if ($element.TryGetCurrentPattern([Windows.Automation.ValuePattern]::Pattern, [ref]$pattern)) { $value = $pattern.Current.Value }
                    $toggle = ''; $pattern = $null
                    if ($element.TryGetCurrentPattern([Windows.Automation.TogglePattern]::Pattern, [ref]$pattern)) { $toggle = $pattern.Current.ToggleState.ToString() }
                    [pscustomobject]@{ Type=$c.ControlType.ProgrammaticName; Name=$c.Name; Id=$c.AutomationId; Enabled=$c.IsEnabled; Value=$value; Toggle=$toggle }
                } catch [Windows.Automation.ElementNotAvailableException] { }
            }
        }
        'press' { Press $Name $Id }
        'set' { Set-Value $Name $Id $Text }
        'toggle' {
            if (-not $State) { throw 'Supply -State On or Off.' }
            $pattern = Pattern (Find-Control $Name $Id) ([Windows.Automation.TogglePattern]::Pattern) 'Toggle'
            if ($pattern.Current.ToggleState.ToString() -ne $State) { $pattern.Toggle() }
            if ($pattern.Current.ToggleState.ToString() -ne $State) { throw 'Toggle did not reach requested state.' }
        }
        'pick' {
            if (-not $Text) { throw 'Supply -Text with the item name.' }
            $combo = Find-Control $Name $Id
            $expand = Pattern $combo ([Windows.Automation.ExpandCollapsePattern]::Pattern) 'ExpandCollapse'
            $expand.Expand()
            Start-Sleep -Milliseconds 300
            $item = Find-Control $Text ''
            (Pattern $item ([Windows.Automation.SelectionItemPattern]::Pattern) 'SelectionItem').Select()
        }
        'settings' { Press 'Settings' '' }
        'skip' { Press 'Skip' '' }
        'name' { Set-Value 'Your name' '' $Text; Press 'Continue' '' }
        'unlink' { Press 'Unlink' '' }
        'unlink-confirm' { Press-UnlinkDialog 'Unlink' }
        'unlink-cancel' { Press-UnlinkDialog 'Cancel' }
        'clear' { Press 'Clear message' '' }
        'refresh' { Press 'Refresh code' '' }
        'create' { Press 'Create code' '' }
        'enter' { Set-Value 'Six character code' '' ($Text -replace '-', ''); Press 'Connect' '' }
        'confirm' { Press 'Confirm pair' '' }
        'send' { Set-Value '' 'ComposerTextBox' $Text; Press 'Send' '' }
    }
} catch { [Console]::Error.WriteLine($_.Exception.Message); exit 1 }

