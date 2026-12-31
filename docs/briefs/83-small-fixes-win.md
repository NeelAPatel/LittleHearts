# 83 · Windows: drop message and About you after restore

Read AGENTS.md, docs/plan.md, docs/conventions.md and docs/compatibility.md first. You are in a git worktree; do not commit, push or change branch. Smallest change possible.

## 1. Drop while pairing
Show exactly `Pairing dropped. Please try again.` when:
- this side's relay connection drops during an unfinished pairing (Creating, Joining, Comparing, including after this side confirmed if the attempt is then lost), and
- the relay sends `pair.failed` with reason `cancelled` (the relay uses it for both a partner drop and a partner cancel).

The side that pressed Cancel shows nothing. "Code expired." and the verification errors stay. A drop while Unpaired or Paired shows nothing new. `replaced` (close code 4000) keeps its message. The message must survive the reconnect (check that `ready` or another frame does not clear it at once) and be visible on whichever pairing page the user lands on, including code entry. No relay or protocol change. The Mac app does the same.

## 2. "About you" asked again after restore
When state.dat is damaged or missing, `AtomicFileStorage.LoadAsync` restores from keys.dat, which lacks `AboutYouCompleted`, `OwnName` and the own avatar (`Settings.Avatar`), so the app asks "About you" again. Put those three in the key copy and restore them, so the partner is not sent a blank profile either.
- Old keys.dat files without these fields must still restore the pairing as before.
- A failed rewrite of keys.dat must still delete it only when the pairing keys themselves are stale, never because only these three fields differ.
- Do not restore other settings. Check the uninstall "Keep pairing" and unlink paths are unaffected, and that unlinking still erases the name and avatar with the copy.

## Tests
Add unit tests for both fixes in windows/LittleHearts.Core.Tests. Run the Windows unit tests (relay tests only against a local relay or the test relay, never the live one), build the app, then `.github/scripts/format.sh windows`.

## Safety
Never install, uninstall, run over, stop, or read the data of the public "Little Hearts" app on this PC. Never contact the live relay.

## Report
Write `docs/briefs/83-small-fixes-win-report.md`, short: files changed, exact test results, what is untested, and how a person can try each fix in the Developer build.
