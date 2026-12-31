# Brief: full test of 1.1.0, Windows and relay half

This is a test task. Do not fix product code, do not commit or push, do not deploy anything, never contact the live relay, and do not install, uninstall, start or stop any installed app (Claude does the hands-on runs).

## 1. Automated checks
Run, the way `.github/workflows/test.yml` does: relay (`server`: typecheck, test), Windows Core tests with the local relay (`.github/scripts/with-local-relay.sh`), Avatar tests, a Release x64 build, `.github/scripts/format.sh windows`. Run the cross-platform and upgrade tests only if they work on Windows alone. GitHub already passed on this commit, so say plainly anything you could not run rather than working around it.

## 2. Feature matrix
From `docs/plan.md`, `docs/ui-spec.md`, `docs/releases/1.1.0.md` and the README, list every user-visible feature and promise of the Windows app and the relay (pairing code, expiry, refresh, cancel, drop; emoji confirm; About you; names, avatars, partner overrides; send, clear, 150 limit, held note while offline, auto-clear; hide message / hide name; notifications; theme, background, animations; login and taskbar switches; unlink; uninstall keep / not keep and reinstall; key-copy restore; offline and Update needed notices; update check before and after pairing; send log; relay limits such as 100 couples, 30-day expiry, no message text in logs). For each: the automated test that covers it (name it), or a numbered hand test with expected result. Read the code where the docs and behavior may differ, and list suspected bugs with file:line.

## 3. UI driver
Write `docs/briefs/84-drive.ps1`, extending the UI Automation approach of `windows/update-trial/lh-dev.ps1` with a `-App LittleHearts|LittleHeartsDeveloper` parameter and actions for the hand tests that script lacks: skip or set name on About you, list the visible controls and their text/state (`dump`), press a control by name or id, set a text box, toggle a switch, pick a combo item, open Settings, unlink (with confirm and cancel), clear the received note, refresh the code. Never kill or uninstall anything on its own. It must parse in Windows PowerShell 5.1.

Write the report to `docs/briefs/84-full-test-win-report.md`, short: results with counts, the matrix, suspected bugs, what you could not run. No personal details or local user paths.
