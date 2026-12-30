# Brief: scripts for the XPS side of the update tests (#77)

Write scripts only. Your sandbox cannot drive the desktop or read the real AppData/registry, so do not try to run the app or the installer. The caller runs your scripts in a normal Windows PowerShell 5.1 shell and reports failures back.

## 1. `windows/update-trial/lh-dev.ps1`
One driver, `-Action <name>`, for the installed **Little Hearts Developer** only. Never touch the public "Little Hearts" (process, install, registry or data): match processes by the exact exe path `%LOCALAPPDATA%\Programs\LittleHeartsDeveloper\LittleHeartsDeveloper.exe`. UI Automation only (patterns such as Invoke and Value): no mouse, keyboard synthesis or screenshots. If a control offers no pattern, say so in your report rather than adding input synthesis.

Read the XAML and view code under `windows/LittleHearts/` to get automation IDs and the real flow. `click-update.ps1` shows how Settings and the collapsed About expander are reached.

Actions (each prints short plain lines, exits non-zero with a clear reason, and waits on a condition with a timeout instead of fixed sleeps):
- `status`: installed version, running, which view is shown, partner name and presence if paired.
- `create`: press Create code, print the code and expiry.
- `enter -Code XXX-XXX`
- `words`: print the emoji / safety words on the confirm screen, without confirming.
- `confirm`
- `send -Text "..."`: send and wait for the delivery status; print it.
- `messages`: print the received and sent message text and status (test messages only).
- `restart`: stop and start the Developer app, wait until it is back.
- `check` / `install-update`: Settings, About, Check for updates, then Install update; `install-update` waits for the app to come back and prints the new version.
- `backup`: copy `%LOCALAPPDATA%\LittleHeartsDeveloper` to a new timestamped folder beside it (app stopped while copying) and print the path. Never overwrite or delete a backup.
- `uninstall`: run the Developer uninstaller quietly. Check the `.iss` to make sure the data folder survives; back up first regardless.
- `install -Installer <path>`: quiet install, start the app.
- `restore -From <backup>`: only into the Developer data folder, moving the current one aside instead of deleting it.
- `log`: last 20 lines of the app log.

## 2. `windows/update-trial/try-update.ps1`
Add optional `-From x.y.z` and `-To x.y.z`: build and serve exactly those versions (quiet install of From first). Add `-NoInstall` to serve To to whatever is already installed. Defaults behave as today. Do not let it silently downgrade: if the installed version is above From, stop with a message.

## Rules
Keep it short and plain. Parse-check both scripts. Do not commit, push, or edit app code. Report: what each action relies on, and anything you could not verify.
