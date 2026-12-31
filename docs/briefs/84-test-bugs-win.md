# 1.1.0 test bugs (Windows)

Small, minimal fixes. Do not commit. Write your report to `docs/briefs/84-test-bugs-win-report.md`.

1. **Expired pairing code does not refresh.** `windows/LittleHearts.Core/CoupleClient.cs`, `case "pair.failed"`. The relay sends `pair.failed` with reason `expired` at expiry, just before the client's own renewal timer fires, so `Reset()` cancels the renewal and shows "Code expired.". When we created the code and no partner has joined, request a new code instead (the Mac does this: `macos/Sources/CoupleCore/Client.swift` around line 968). A joiner who entered an expired code must still see the error. A cancelled or explicitly abandoned pairing must not restart. Avoid creating two codes if the local timer also fires. Add a Core test.
2. **Light theme on dark Windows gives a dark note popup with black text.** `windows/LittleHearts/PanelWindow.xaml.cs` sets `RequestedTheme` on `PanelFrame` only; the window root and backdrop stay dark. Apply the theme so the whole popup, including title bar, info bars and Mica/Acrylic backdrop, follows the app setting. Check `ApplyBorderColor` still works. Check other windows for the same mistake.
3. `docs/releases/1.1.0.md`: add one plain line each for the two Windows fixes; mention the Mac "Check for Updates…" menu entries and that in-app update on Mac needs the app in a writable Applications folder (verify both in the Mac sources).

Run the Core tests, a Release x64 build and `dotnet format --verify-no-changes`.
