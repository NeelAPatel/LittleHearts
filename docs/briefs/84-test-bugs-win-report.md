# 84: Windows test bugs report

- A creator with a displayed, unjoined code now requests a replacement when the relay reports expiry. The expiry timer checks its cancellation and current code inside the client lock, preventing a second request if the relay wins the race. Expired join codes and failures after a partner joins still show the error; cancelled attempts do not renew.
- The panel applies the selected theme to its window root, so the title bar, notices and backdrop inherit it. Border colour follows the root's actual theme. Settings already applies its theme to the root; no other application window had the same issue.
- Updated the 1.1.0 notes. Mac source confirms the status menu and Settings update entries, and the updater checks that the app bundle and its parent are writable.
- Added an expired-join test and a creator renewal integration test. The latter was skipped because no local test relay was available. Existing expiry tests cover a renewal already in progress and expiry after joining.

Validation:
- Core tests, Release: 146 passed, 22 skipped (including relay-dependent tests); 0 failed. The first sandboxed run could not create isolated test registry keys; the rerun with registry access passed.
- Release x64 Windows app build succeeded. NuGet vulnerability metadata was unavailable.
- `dotnet format whitespace windows --folder --verify-no-changes` passed.
- Full `dotnet format --verify-no-changes` for the app did not pass: it reports existing whitespace in `windows/LittleHearts/App.xaml.cs:143`. The Core test project check also exited nonzero with existing CA1416 warnings and workspace loading warnings.
- The popup's appearance and border were not visually tested; no app was launched or installed.

No commit made.
