Implemented the two trial scripts:

- [lh-dev.ps1](../../windows/update-trial/lh-dev.ps1) drives the installed Developer app using UI Automation. Pairing actions rely on the pairing controls; `words` relies on the emoji appearing next to the confirmation prompt in the automation tree. Messaging actions rely on the composer and message status controls. Update actions rely on Settings and the About expander. `restart`, `backup`, `restore`, `install`, `uninstall`, and `log` use the Developer executable and data paths.
- [try-update.ps1](../../windows/update-trial/try-update.ps1) accepts `-From`, `-To`, and `-NoInstall`, and refuses a base install that would downgrade the installed version.

`-NoInstall` also requires `-Key` and `-PublicKey` matching the installed app’s update configuration; a newly generated signing key cannot authenticate updates to an existing installation. The installed app must also point to the local trial feed.

Silent uninstall preserves pairing files but removes messages and some partner profile data, so the script backs up first. Both scripts passed a PowerShell parse check and `git diff --check`. I did not run the app, installer, or UI actions, so automation-tree exposure, update relaunch, and installation behavior still need verification on the XPS.

## Run on the XPS with the Mac, 2026-12-30 (Developer builds, test relay)
- Paired XPS 1.0.7 with Mac 1.1.0 (emoji matched); messages both ways; both apps restarted and stayed paired.
- XPS 1.0.5 (built from dev) with Mac 1.1.0: pair survived the uninstall and reinstall over kept data.
- XPS 1.0.5 to 1.1.0 by installing over it: the dev-built 1.0.5 has no Install update button.
- Mac 1.0.5 with XPS 1.1.0, and Mac 1.1.0 to 1.1.1 update: pair survived, messages arrived.
- XPS 1.1.0 to 1.1.1 with the Install update button: back in about 10 s, still paired.
- After the Mac unlinked, the XPS showed unpaired.
- Core tests with the test relay: 155 passed, 2 skipped. Avatar: 15 passed.
- Not covered: the release workflow, the real signing key, the public identity.
- Found in the scripts and fixed: the panel is reopened by starting the exe; the About you screen after pairing is detected.
