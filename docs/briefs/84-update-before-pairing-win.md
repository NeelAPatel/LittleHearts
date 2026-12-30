# Brief: Windows "Check for updates" before pairing (1.1.0)

Windows only (`windows/`, plus your report). Do not commit, switch branch or push. Do not install, uninstall or stop any app. Stock WinUI 3 controls. Keep the change small.

## Problem
`App.ShowSettingsWindow` returns unless paired, and the tray "Settings" item is hidden unless paired, so an unpaired person (or one who sees "Update needed") cannot check for updates. Mac already can (see `showUpdateWindow` and `UpdateControls` in `macos/Sources/CoupleApp`).

## Change
- When not paired, the tray menu shows "Check for updates" (hidden when paired, where Settings already has it). Choosing it opens a small window with the version, the update status, Check / Install / Open releases, and Send log, and starts the check at once, as Mac does.
- Reuse the existing update code and controls in `SettingsWindow` (for example an updates-only mode that shows just the About group). Do not duplicate the check/install logic.
- If pairing completes while it is open, nothing breaks. Unlinking while it is open must not close it unexpectedly (App closes the settings window on leaving Paired today).
- The paired Settings window behaves exactly as before.

## Done
`dotnet test windows/LittleHearts.Core.Tests` passes, the app builds in Debug, and `.github/scripts/format.sh windows` changes nothing. Write `docs/briefs/84-update-before-pairing-win-report.md`, short: what changed, what you verified, what you could not. No personal details or local user paths.
