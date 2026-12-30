# Mac: two 1.1.0 small fixes

Work only in this worktree. Do not commit, push, or touch other worktrees, `windows/`, `server/src`, or any installed app or its data. Never use the live relay; use a local `wrangler dev` only (delete `server/.wrangler` before each repeated run). Do not launch the app.

## 1. Dropped pairing message
In `macos/Sources/CoupleCore/Client.swift`, show exactly `Pairing dropped. Please try again.`
- when our own connection drops while a pairing is in progress (today `Pairing ended`);
- on `pair.failed` with any reason other than `expired` (today `Pairing cancelled`).

Leave `Code expired`, `Code not valid`, `Pairing failed`, `Pairing check failed` as they are. The side that presses Cancel must still show no error. Check the message is actually visible on the screen the user lands on, and is not overwritten on reconnect. Check both roles.

## 2. "About you" asked again after a restore from backup
Windows asks name and picture again after it restores from its backup copy. Find out whether the Mac can do the same. First read how Windows gets there (read only), then test on the Mac each case where `secrets.json` and/or `state.json` is damaged or missing and the pairing survives through `secrets.backup.json`, for a client that had already completed About you (and one that had not).
If the Mac asks again in any of them, fix it with the smallest change: a restored, previously completed pairing must not show "About you" again; one that never completed it still must. Don't invent a name or avatar. Keep old saved data readable, and don't weaken the rule that unlink, cancel or uninstall leaves no recoverable pairing.

## Tests and report
Add or update tests for both, run `swift test` in `macos/`, including relay integration tests against the local relay (`COUPLE_RELAY_TEST=ws://127.0.0.1:<port>/ws`). Keep the diff small. Write `docs/briefs/mac-small-fixes-110-report.md`: which cases asked "About you" before and after, what Windows does, files changed, test counts, and anything unverified.

## Follow-up (review of the first pass)
- The `about-you-complete` marker is filtered out of `secrets.backup.json` (`updateBackup` copies only credentials, token, pair-confirming), and your own name and avatar are still lost on restore, which would send the partner a blank profile.
- Replace the marker with one secrets value holding "completed + own name + own avatar", included in the backup. Keep it in step from one place (e.g. `persist()`), including later name/avatar edits, and fill it in for existing installs that completed About you before this change. A failure to write only this value must not fail the command or destroy the existing pairing copy.
- On load, when the pairing survives and state lost completion, restore the flag, name and avatar. Never override intact state.
- It must be removed whenever a pairing is discarded (unlink, cancel, failed pairing, reset), so a new pairing asks About you again.
- Test: state damaged; secrets damaged; both damaged with a good backup; upgrade fill-in; incomplete profile still asks; unlink then re-pair asks; restored profile sends the saved name and avatar.
- Run tests with `swift test --disable-sandbox` (that was why they could not run), including the relay integration tests. Update the report.
