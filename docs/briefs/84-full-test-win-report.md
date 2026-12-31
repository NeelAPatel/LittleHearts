# Windows and relay full test — 1.1.0

Commit `c40e95a`. This is a test report, not a release approval. No installed app was operated and no live relay was contacted. Hand tests below are **not run**. Test names indicate intended coverage, not a passing result.

## Results

- PowerShell 5.1 parser: **1 passed** (`84-drive.ps1`); runtime UI behavior **not tested**.
- CI relay typecheck and tests: **2 not run** (Node/npm and installed dependencies unavailable).
- Core with local relay and Avatar CI commands: **2 blocked** (Git Bash fails to start with Win32 error 5; local relay also needs Node).
- Windows format command: **1 blocked** (same Git Bash failure).
- Release x64 build: **1 passed**, with 2 NU1900 warnings because NuGet vulnerability metadata was unavailable. Default identity check passed: Developer executable exists and public executable is absent..
- Cross-platform: **not run**, requires the Mac client and Swift. Windows upgrade: **not run**, needs the unavailable local relay and Git Bash; it tests saved data, not installers.
- Hands-on matrix: **23 hand tests not run**. The driver is a helper, not a test result. `dump` can expose names and messages; use only disposable test data. Run the driver against a deliberately selected, already-running test instance and relay. It never starts or stops an app. Example: `powershell -File docs/briefs/84-drive.ps1 -App LittleHeartsDeveloper -Action dump`. Use `-Name` or `-Id` for `press`, `set`, `toggle`, and `pick`; `-Text` for values/items and `-State On|Off` for toggles. Expand Settings sections first if needed. `unlink` opens the dialog; explicitly choose `unlink-cancel` or `unlink-confirm`. The driver deliberately rejects ambiguous controls; inspect `dump` if a control cannot be found.

## Feature matrix

Automated tests listed cover the indicated logic only; GUI/OS and real installer behavior require the numbered checks. All partner and relay checks use disposable identities and an isolated test relay.

| Feature / promise | Automated coverage and/or hand test |
|---|---|
| Windows 11 install, unsigned warning, tray, launch at sign-in, reconnect | H1: Install a test build, follow warnings and open from tray; restart/sign in and verify reconnect and panel. |
| One partner, six-character single-use code, 10-minute expiry, refresh/copy, invalid/reused code | `relay.test.ts` “rejects wrong, reused and refreshed codes and cancels attempts”; `PairExpiryTests.ExpiredPreviousCodeDoesNotInterruptRenewal`. H2: create/copy/refresh, try old and invalid codes; wait ten minutes and verify replacement. |
| Cancel, disconnect, dropped pairing and retry wording | `PairExpiryTests.DisconnectDuringUnconfirmedPairingShowsRetryMessageAndKeepsItAfterReady`, `RelayTests.BadCodeAndCancel`. H3: cancel/drop each side during pairing; both return safely and display the retry message as applicable. |
| Matching emoji and both confirmations before pairing | `relay.test.ts` “enforces capacity and rejects malformed and oversized frames”; H4: compare emoji on both sides; confirm only one, then both; mismatch/cancel must not link. |
| About you, default/nonblank name, avatar, skip, restore without prompting | `PreferencesTests.AboutYouCompletionSavesTrimmedOwnNameAndAvatarOrCanBeSkipped`, `PairResetTests.LegacyPairWithoutMarkerIsNeverResetEvenWithoutAboutYou`. H5: skip, then pair afresh and set name/avatar; check blank name cannot continue and restored pairing skips this screen. |
| Profile names and avatars, partner overrides, save/cancel, received profile updates | `PreferencesTests.PartnerProfileOverridesAreLocalAndResetToTheirReceivedValues`, `RelayTests.ProfilesAndEdits`. H6: edit both profiles, toggle partner choices and cancel/save; check display and delivery on next message. |
| Send, latest message, delivery status, 150 graphemes including emoji | `TextLimitsTests.SharedTextVectorsMatch`, `RelayTests.PairSendOfflineLatestRestartAndUnlinkOnline`. H7: send 150 characters including emoji and attempt 151; receiver sees latest and sender status. |
| Clear received message and auto-clear Never/1/8/24 hours | `PreferencesTests.TimerClearsAndPersistsReceivedMessage`. H8: clear via button; exercise each timer and restart, checking only the received note disappears at the chosen time. |
| Offline holds only latest, delivered then deleted, status | `RelayTests.OfflineProfileAndHeldMessageSurviveRestart`, `HeldLabelTests.OnlinePartnerChangesDeliveredHeldMessageToSent`, relay test “deletes the held message when its recipient acknowledges it”. H9: disconnect recipient, send two notes and reconnect; only newest arrives and status changes. |
| Server/partner presence, offline and Update needed notices | H10: disconnect relay and partner separately; restore each; use a controlled incompatible test peer and verify notices and recovery. |
| Notifications default on, native popup and privacy switches | `NotificationDecisionTests.DefaultsAndPrivacyAreApplied`. H11: test notification and incoming message with each hide switch and both together; hidden message says “wants to say something!”, hidden name says “Your partner” and hides avatar. |
| Heart badge 24 hours, new-message appearance | H12: receive a note, observe tray heart and verify expiry after 24 hours; verify panel and timestamp. |
| Theme, background, animations and animation origin | H13: choose each Settings option; verify appearance and sent animation, persistence after restart and OS appearance behavior. |
| Start at login and show in taskbar switches | H14: switch each off/on, restart/sign in and verify actual startup and taskbar visibility, including persistence. |
| Unlink with cancel/confirm; remote/offline partner and erase | `TraceErasureTests.UnlinkErasesBothSidesIncludingOfflineRecovery`, `RelayTests.OfflineUnlinkAndResendAfterRestart`. H15: cancel then confirm; verify warning, pair and messages remain on cancel; both sides reset on confirmation, including offline reconnection. |
| Uninstall keep pairing / erase and reinstall | `KeepPairingTests.TrimKeepsOnlyPairingAndOwnData`, `UninstallCleanupTests.DeletesOnlyAppFilesAndMatchingRegistryEntries`. H16: on disposable installs exercise both uninstall choices; reinstall within 30 days and verify kept own profile/settings but cleared messages/partner profile; erase unlinks. |
| Key-copy recovery and damaged state | `KeyCopyTests.RestoresMissingOrDamagedState`, `StorageAndFrameTests.PartialStateRestoresKeyCopy`. H17: using disposable test data only, restore key copy and verify reconnection and no About you prompt. |
| Update check before pairing, after pairing, download/install and preserve state | `SignedUpdateTests.SignedUpdateValidAndTamperedInstaller`, `ReleaseVersionTests.ComparesVersions`. H18: use controlled update feed/builds; check tray menu unpaired and Settings paired, install newer build and confirm pairing/settings persist. |
| Manual update from older version, unsigned warning and known 1.0.3 downgrade issue | H19: on disposable install update from older version without uninstalling and verify state; reproduce known 1.0.3 downgrade behavior only on test builds. |
| Send log, pairing ID, log privacy | `RelayTests.PairAndSendLogsMessageIdsWithoutMessageTextTokensOrPairingCode`, `ClientLoggingTests.PairTimingLogsUseAllowListedFields`, relay test “upgrades an old schema and logs only fixed allowed fields”. H20: inspect disposable log and Send log action; confirm useful ID and no text, tokens or keys. |
| End-to-end confidentiality, no wrong recipient, no stored IP | `TamperTests.ForgedOrPlaintextMessagesAreNeverShown`, relay test “does not deliver a message to an unrelated pair”. H21: inspect isolated relay data/logs for ciphertext only and no stored IP or plaintext; test unrelated pair. |
| 100-couple limit and 30-day expiry | relay tests “enforces capacity and rejects malformed and oversized frames” and “sweeps stale links, removes held messages and reschedules connected survivors”. H22: use isolated clock/capacity-controlled relay; verify full refusal and stale cleanup. |
| Panel keyboard interaction and accessibility, scroll, native settings | H23: keyboard through code entry (paste/arrows/backspace), long message, profile editor and dialogs; verify accessible labels, focus, scrolling and visible controls. |

## Suspected bug / documentation differences

- **Expiry race:** `windows/LittleHearts.Core/CoupleClient.cs:742` schedules automatic renewal, but `windows/LittleHearts.Core.Tests/PairExpiryTests.cs:120` demonstrates that an `expired` relay frame while displaying the code resets the client to unpaired. If that frame arrives before the local renewal wins, automatic refresh promised in `docs/plan.md` may not occur. H2 should exercise the boundary repeatedly with a local relay. This is a code-based suspicion, not a reproduced failure.
- The UI spec's emoji-picker and Settings descriptions conflict with later portions of the same spec and the current code. H5/H6 check the actual user-visible flow; the intended picker needs clarification if the results differ.

## Limitations

No hand tests, installer operations, runtime driver checks, relay tests, compatibility tests or update installs were performed. No claim is made that the GitHub result was independently verified. Formatting was not applied. The report contains no app data or local user paths.



## Hands-on results (XPS and Mac, added after the audit)
Public builds on the live relay, test data only, buttons driven by script, nothing seen on screen.

**Passed:** pairing with emoji confirm; 1.0.5 with 1.1.0 pairing in both directions, then upgrading each side; code refresh by button; notes both ways; offline hold (only the newest arrives); clear; 150-character limit; unlink cancel and confirm; unlink from either side; uninstall keeping pairing and reinstall on both; uninstall without keeping (partner unpaired, XPS data and login entry removed).

**Failed:**
- Windows: an expired pairing code returns to the start screen with "Code expired." instead of refreshing. The relay's `pair.failed expired` arrives just before the local renewal timer (`CoupleClient.cs`, `pair.failed` case). Same code in 1.0.5.

**Minor:**
- Windows: uninstall without keeping left `unins000.exe` in the install folder (seen once).
- Mac: "Pairing dropped" text stays while typing a new code; a partner unlink shows no explanation; release notes omit the Check for Updates menu entries and the need for a writable Applications copy.

**Not tested:** tray menu (including update check before pairing), notifications, layout, themes, animations, settings switches, profile editing, start at login, taskbar, auto-clear timing, send log, download warnings, a real published in-app update, every-release compatibility matrix.

## XPS settings and screens (two copies on the XPS, public 1.1.0)
**Passed:** every Settings switch and list applies and survives a restart; start at login adds and removes its entry; notification history shows the right wording (normal, hidden message and name, off, test); log holds no message or name text; renaming yourself; partner nickname and emoji; emoji picker; Check for updates reports a failure as expected before publishing.

**Failed:** with Windows dark and the app set to Light, the note popup stays dark while its text turns black, on both Mica and Acrylic. Settings is correct. `PanelWindow.UpdateState` themes `PanelFrame` only, not `WindowRoot`; unchanged since 1.0.5.

**Still not tested:** tray menu, notification popups on screen, animations in motion, taskbar icon menu, auto-clear timing, reused code.

## Retest from dev c48cd41 (XPS and Mac)
**No failures.** GitHub tests passed on the commit.
- Public 1.0.5 to public 1.1.0 on the live relay, upgrading the XPS first and the Mac first: stayed paired, notes both ways at mixed versions, no dialogs.
- Developer builds on the test relay with a local signed feed: 1.0.5 to 1.1.0, then in-app update to 1.1.1, one unbroken pairing; fresh 1.1.0 pairing updated in the other order. Stayed paired both times.
- XPS again: settings and persistence, notification wording, log privacy, uninstall keeping pairing and reinstall, uninstall without keeping.

**Not covered:** a real GitHub-published update, the public build's updater (its feed does not exist until published), download warnings, tray and menu bar menus, notification popups on screen, start at login after a restart.

**Known minor, not fixed:** an uninstaller file can be left in the Windows app folder; on Mac, "Pairing dropped" lingers while typing a new code and a partner unlink is not explained.
