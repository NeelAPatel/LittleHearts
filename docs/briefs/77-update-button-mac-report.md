# 77: Mac update button report (30 December 2026, macOS 27.4)

The button is built. Sparkle 2.11.1 is packaged in every Mac build; it is used only when a build is given a feed URL and
public key, otherwise the old "check GitHub" behaviour stays. "Check for Updates…" in the icon menu works before pairing.
Codex wrote the first version of the app code; fixes, packaging, the release workflow and testing were done after.

## Tested
- Full Mac tests: 108 run, 2 skipped, 0 failed (with a local relay). Formatter run.
- Real update code on a patched copy (own app ID and data folder, local feed and relay, temporary key, clicks made by
  code): update and relaunch with keys, pairing and settings kept and a new message received; altered download and
  altered feed refused; older version not installed; read-only folder refused; build without a feed unchanged.
- `make-appcast.sh` and `build-dmg.sh` produced the images and signed feeds used above.
- Developer build (with and without a feed) and a public build (copy with another ID, throwaway home folder) start and
  load Sparkle.

## Not tested
- The screens themselves (no screen control): layout, buttons, the Software Update window.
- The release workflow on GitHub, a feed served by GitHub, the real key.
- A quarantined, approved copy updating; notifications and start at login after an update; a non-admin account.

## Before 1.1.0
1. Create the real key once, on the Mac, after a public build (`LITTLEHEARTS_PUBLIC=1 sh macos/build-app.sh`):
   - `B=macos/.cache/build-release/artifacts/sparkle/Sparkle/bin`
   - `$B/generate_keys` (saves the key in your Keychain and prints the public key)
   - `$B/generate_keys -x /tmp/sparkle.key`
   - `gh secret set SPARKLE_PRIVATE_KEY < /tmp/sparkle.key`
   - `gh variable set SPARKLE_PUBLIC_KEY --body "<the public key>"`
   - Save the contents of /tmp/sparkle.key in a password manager, then `rm /tmp/sparkle.key`.
2. Raise `VERSION` to 1.1.0 and add the release notes.
3. Check the screens by eye, and a mixed old/new pair (Mac and Windows) sending both ways.

## Mac and Windows mixed-version run (30 December, test relay)

Developer builds. The Mac builds had uncommitted test hooks so they could be driven without screen control. The Windows
results come from the Windows side. All passed:

| Case | Result |
| --- | --- |
| Pair by code, emoji match, messages both ways | Pass |
| Restart both apps, pairing and messages | Pass |
| Windows 1.0.5 with Mac 1.1.0 | Pass |
| Windows 1.1.0 installer run over 1.0.5, pairing kept | Pass |
| Mac 1.0.5 with Windows 1.1.0 | Pass |
| Mac 1.1.0 copied over 1.0.5, pairing kept | Pass |
| Mac 1.1.0 to 1.1.1 by its button while paired | Pass |
| Windows 1.1.0 to 1.1.1 by its button while paired | Pass |

Not tested: the screens by eye, the real signing key, the GitHub release and its feed, public builds, the live relay,
quarantined downloads, installing from a disk image by hand, notifications and start at login after an update.
For the Mac 1.0.5 case the stored highest version was lowered by hand; the app normally refuses to go back.
