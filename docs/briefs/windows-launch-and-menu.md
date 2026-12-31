# Brief: tray menu direction and the offline banner at launch (Windows)

1. `windows/LittleHearts/LittleHearts.csproj`: update `H.NotifyIcon.WinUI` from 2.4.1 to 2.5.0-beta.3. 2.4.1 always
   opens the second-window menu downward; the newer version places it `Top` above a bottom taskbar, so WinUI's own
   menu animation runs bottom-up. Change lock files too if the repo has any.
2. `windows/LittleHearts/PanelWindow.xaml.cs`: the "Server offline" `InfoBar` shows at once on launch because
   `client.Online` starts false. Show it only after the client has stayed offline for 4 seconds (one-shot
   `DispatcherQueueTimer`); hide it immediately when online. No other wording or layout changes. Check whether
   another Windows view shows the same notice and treat it the same way.

No custom menu or animation code. Do not build (no network). No commit.
