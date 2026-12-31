# 77: Mac update button with Sparkle 2 (1.1.0)

Swift/SwiftUI, Apple HIG, no web views, short plain wording. Do not launch any app, use the keychain, touch ~/Library or
/Applications, commit or push. You have no network: Sparkle 2.11.1 is already resolved in `macos/.cache/swiftpm`,
build path `macos/.cache/build-dev`. Build with `sh macos/build-app.sh` (another agent is editing that script; don't).

Package.swift, build-app.sh (embeds and signs Sparkle, writes SUFeedURL/SUPublicEDKey) and make-appcast.sh are already done; don't change them.
Always `export CLANG_MODULE_CACHE_PATH="$PWD/macos/.cache/clang"` from the repo root before swift or the build script.

1. `Sources/CoupleApp/Updater.swift`: our own `SPUUserDriver` (never SPUStandardUserDriver, never show release notes).
   `docs/briefs/.ref-driver.swift` shows working method signatures from a trial (copy the signatures, not its file-driven behaviour).
   - Active only when Info.plist has non-empty `SUFeedURL` and `SUPublicEDKey`. Otherwise the current behaviour in
     `AppModel.checkForUpdates` stays exactly as it is (including Developer builds saying they don't check).
   - When active (any build), "Check for updates" asks Sparkle. Nothing is automatic or silent: show
     "Version X is available." with an "Update" button; only that click downloads and installs, then "Restart to update"
     is not needed: proceed to install and relaunch. Show progress (ProgressView) and a Cancel while downloading.
   - If the app bundle or its folder isn't writable, or Sparkle errors, show a short message and the existing
     "View latest release" button. Never trigger an administrator password prompt.
   - Up to date: "Little Hearts is up to date." (use `AppStorageIdentity.displayName`).
   - Every Sparkle reply/acknowledgement closure must be called exactly once, including when Settings closes.
   - Permission request: reply no automatic checks, no system profile.
2. UI in `SettingsAboutView` (SettingsView.swift). Confirm Settings is reachable before pairing and say where in your report;
   if not, add the smallest native way.
3. Check that quitting for relaunch works with `applicationShouldTerminate` and does not unlink or lose anything.
4. Put the pure state/decision logic (which state shows which text and buttons) in `Sources/CoupleCore` and unit test it.
   CoupleCore must not import Sparkle.
No changes to the message format, pairing, storage, or anything else.
Run `swift build` and `swift test` (with `--disable-sandbox --cache-path .cache/swiftpm --build-path .cache/build-dev` in macos/)
and `.github/scripts/format.sh mac`. Report briefly in `docs/briefs/77-update-button-mac-report.md`. Don't stop until it compiles and tests pass.
