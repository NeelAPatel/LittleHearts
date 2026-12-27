# Brief: connect the WidBar widget to Little Hearts 1.0.5 (prototype)

Work only in this worktree. Edit only `windows/widbar/` (and a short report). Do not build, commit, deploy or register. No change to `windows/LittleHearts*`.

**Approved design:** `mockup/widbar-e2e/index.html` (read its CSS and script). It replaces all dummy data. Build natively in WinUI 3 with stock controls, theme resources and Fluent System Icons (FluentIcons.WinUI). The taskbar arrival animation in `WidgetPreview.cs` is already right: keep it.

## Data (new file, e.g. `LittleHeartsState.cs`)
- File: `%LOCALAPPDATA%\<WindowsBuildIdentity.Current.DataRoot>\default\state.dat`, DPAPI `ProtectedData.Unprotect(..., CurrentUser)`, JSON of `LittleHearts.Core.ClientData`.
- **Read only.** Never write, move or delete anything there. Do **not** use `AtomicFileStorage` or `DpapiStorage` (loading has side effects). Open with `FileShare.ReadWrite | FileShare.Delete` and close at once, so the app can always replace the file.
- Deserialize into a private DTO holding only: `Confirmed`, `Received`, `ReceivedAt`, `LastSent`, `PartnerName`, `PartnerAvatar`, `PartnerAvatarOverride`, `Profile`, `Settings.Avatar`. No keys or tokens. Never log message text, names or file contents. Zero the decrypted bytes after use.
- Name and avatar: the same rules as `CoupleClient.Profile` (CoupleClient.cs ~line 57). Own avatar is `Settings.Avatar`.
- Watch with `FileSystemWatcher` (the app replaces the file by rename) plus a 2 s poll fallback; marshal to the UI thread. A failed or partial read keeps the last state and retries. File missing or `Confirmed` false: show no message ("Pair in Little Hearts").
- App running: `Mutex.TryOpenExisting(identity.MutexName("default"))`.
- Unread: the widget remembers the last read message id in its own data directory (`Context.DataDirectory`), never in Little Hearts' folder. A new `Received.Id` is unread and plays the arrival once; the first load after start must not replay a read one. `Received` null clears the text.

## Widget
- Taskbar: partner's emoji as avatar, 🩷 while unread. Style "Icon and message" or "Icon only" (drop "None"). Keep width, scroll style, repeat, hide text after reading. Add **Private mode** (taskbar never shows words) and **Animations** (off = no motion; also off when Windows animations are off). Migrate old stored values safely.
- Panel: like the app's main page and the mockup. Header: emoji, name, "Little Hearts is open/closed", round toggle buttons Private mode and Animations, and settings only if the WidBar SDK offers a way to open it (else leave it out and say so). Partner bubble with their emoji and time; your `LastSent` bubble with your emoji, time and status (Sending, Waiting when `Held`, check when `Sent`); private mode replaces their words with "<name> sent you a message." and a Show button. Bottom: a field-shaped button "Write a little note…" plus a disabled-look send circle. Clicking it sets the app's activation event (`EventWaitHandle.TryOpenExisting(identity.ActivationEventName("default"))`); if that fails, show "Open Little Hearts from the Start menu" / tray. No reply box, no Close or Clear buttons. Scroll long messages inside the bubble.
- Toggles changed in the panel must persist the way the SDK allows; check `WidBar.SDK` 2.3.0 (restore may be unavailable to you; then use a small json file in `Context.DataDirectory` shared by panel and settings).
- Remove "Test new message" and dummy strings; update the plugin description (no "dummy") in the csproj and both appxmanifests.

## Deploy without Visual Studio
This PC has only the .NET 10 SDK: the `.wapproj` cannot build. Rewrite `deploy.ps1` to: `dotnet publish` the ExtensionApp (x64 Release, `-p:LittleHeartsPublicIdentity` from `$env:LITTLEHEARTS_PUBLIC` as now), assemble a loose layout folder (exe under the same relative path the wapproj produces, `AppxManifest.xml` generated from the matching appxmanifest with `$targetnametoken$`/`$targetentrypoint$` filled, `ProcessorArchitecture="x64"`, a `PackageDependency` on the Windows App Runtime that `Microsoft.WindowsAppSDK` 2.x needs, `Images`, `Public\plugin.json` from `obj\...\widbar\plugin.json`, `resources.pri`/XAML pri files as needed), then `Add-AppxPackage -Register` it, keeping the current in-place update loop. Fail with a plain message if Developer Mode is off. Add `-NoRegister` to only build the layout. Verify exact layout/manifest rules in docs you can reach and say what you could not verify.

Report (15 lines at most) in `docs/briefs/widbar-hook-report.md`.
