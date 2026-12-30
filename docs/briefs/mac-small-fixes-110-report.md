# Mac 1.1.0 small fixes report

## About you recovery

Windows `AtomicFileStorage` writes a separate `keys.dat` copy only after pairing is complete. That copy contains the pairing keys, token, support ID, role and confirmation, but not `AboutYouCompleted`, the own name or the own avatar. When the main state is damaged or missing, Windows restores the copy and routes to About you again, so the person can enter their name and picture again.

On Mac, completion and own profile fields were previously held in `state.json`. Before this work, damage to that file made a surviving pairing ask About you again. The first pass added a completion marker in `secrets.json`, but its backup filter omitted the marker; even where completion survived, the name and avatar did not. The follow-up replaces it with one recovery value containing completion, own name and own avatar, includes it in `secrets.backup.json`, and keeps it current from `persist()`.

| Case | Before | After follow-up |
|---|---|---|
| State damaged or missing; completed pairing and main secrets survive | Asked again before the first pass. The first-pass marker avoided the prompt but lost name and avatar. | Does not ask again; restores completion, name and avatar. |
| Secrets damaged or missing; good backup; state intact | Pairing restored; intact state determined whether About you appeared. | Same; intact state is authoritative and is not overwritten. |
| State and secrets damaged; good backup; About you completed | Asked again because the backup lacked completion and profile fields. | Does not ask again; restores completion, name and avatar from the backup. |
| State damaged; pairing survives; About you incomplete | Asked again. | Still asks again. |
| No usable pairing backup | Starts unpaired. | Starts unpaired. |
| Existing completed install upgraded while its state is intact | No full profile recovery value existed. | Backfills completion, name and avatar into the secrets file and backup. |
| Pairing unlinked or reset, then paired again | Starts About you for the new pairing. | Starts About you; discarded pairing recovery data is removed. |

The new record is restored only when pairing survives and the state file is missing or damaged. A valid state file always wins. A completed profile on an older install is backfilled from its intact state at startup. If that old state was already lost before the new record was written, the old backup has no name or avatar to recover.

## Pairing feedback

An own connection drop during pairing and any non-expiry `pair.failed` now show `Pairing dropped. Please try again.` The message persists across automatic reconnect and clears when a new pairing starts. Expiry remains `Code expired`; invalid code, pairing failure and pairing check failure retain their existing text. The side that presses Cancel keeps no error. Tests cover both pairing roles, both confirmation stages and the dropped message after reconnect.

## Files changed

- `macos/Sources/CoupleCore/Client.swift`
- `macos/Sources/CoupleCore/Storage.swift`
- `macos/Tests/CoupleCoreTests/ClientTests.swift`
- `docs/briefs/mac-small-fixes-110-report.md`

## Verification

- Full `swift test` outside the sandbox against a local relay: 118 tests, 2 cross-platform skips, 0 failures.
- The app was not launched, so the new message was not checked on screen. `AppModel` sends a failed pairing to the first-run screen, where `PanelNotices` shows `state.error` (read in source).
- Windows behaviour was read in source only; the Windows fix is done separately.
- A backup made before this change has no name or avatar, so it cannot restore them if `state.json` was already lost. Completed installs with intact state are filled in at startup.
