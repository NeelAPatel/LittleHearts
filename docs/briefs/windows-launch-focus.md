# Brief: the panel closes itself right after a hand launch (Windows)

Traced on a real machine: about 240 ms after the panel first shows, H.NotifyIcon's hidden context menu host window
(same process) takes the foreground while its XAML loads, so `PanelWindow` sees `Deactivated` and closes.

Fix in `windows/LittleHearts/PanelWindow.xaml.cs`, `OnDeactivationTimerTick`: when the panel would close but the
foreground window belongs to this process and is not visible (`GetForegroundWindow`, `GetWindowThreadProcessId`,
`IsWindowVisible`), call `SetForegroundWindow` on the panel and return instead of closing. A visible window (tray menu,
Settings, another app) must still close the panel as before. Keep it small, with one short comment saying why.
No other changes. Do not build. No commit.
