# Mac: wait 4 seconds before the "Server offline" banner

The banner flashes at launch, before the first connection. Match the Windows fix (`windows/LittleHearts/PanelWindow.xaml.cs`, `offlineNoticeTimer` on branch `claude/project-thread-7itvmg`):

- When the server is online: cancel any pending wait and hide the banner at once.
- When it is offline and the banner is hidden and no wait is running: start one 4-second wait. Later offline updates must not restart it.
- When the wait ends: show the banner if still offline.

Put this in `macos/Sources/CoupleApp/AppModel.swift` (a published flag kept in step with `state`, running from `start()` even if no state update arrives and even while the panel is closed), and use the flag in `PanelNotices` in `PanelRootView.swift`. The "Update needed" banner and error labels stay as they are. Don't change CoupleCore. Keep it minimal. Run `.github/scripts/format.sh mac` and `swift build` in `macos/`. Don't commit. Report in a few lines.
