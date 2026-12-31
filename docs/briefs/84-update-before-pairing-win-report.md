# Windows update access before pairing

Added a tray "Check for updates" item while unpaired. It opens the existing Settings window in an updates-only mode and immediately runs the existing update check. This window stays open through pairing or unlinking; paired Settings retains its existing behavior.

Verified: `dotnet test windows/LittleHearts.Core.Tests` passed (145 passed, 21 skipped); the Windows app built in Debug; `.github/scripts/format.sh windows` made no changes.

Could not verify: the app's interactive tray and window behavior was not exercised. The test run skipped 21 relay and cross-platform tests.
