# Brief: finish the Windows "Install update" button (1.1.0)

Builds on commit `c876c4c` (see `update-trial-win.md`). Read that code first. Keep it small.

**Never** run an installer or the app, run a script that does, or touch the registry or `%LOCALAPPDATA%`. Build and test only (`dotnet test --filter` for tests that do not write the registry). Do not commit. No real signing key, anywhere.

## 1. Remove the trial identity
Delete `WindowsBuildIdentity.UpdateTrial`, `LittleHeartsUpdateTrial` (MSBuild, `.iss`, `build-installer.ps1` switch) and `--update-now`. Testing uses the Developer identity. Keep `-Version`, `-UpdateFeed`, `-UpdatePublicKey`.

## 2. App
- Plain `http` to `127.0.0.1` is allowed in non-public builds only; public builds accept `https` only.
- Delete `<data root>\update\` after an update: at startup, best effort, in the background, retrying a few times because the installer may still hold the file. Never delete anything else.
- If the signed-feed check fails, also show the existing "Open releases" button.

## 3. Release side
- `build-installer.ps1`: a public build (`LITTLEHEARTS_PUBLIC=1`) sets feed `https://github.com/NeelAPatel/LittleHearts/releases/latest/download/update.json` and reads the public key from `windows/update-public-key.txt` if that file exists. No file (today): build exactly as now. Do not create the file.
- `sign-update.cs sign`: also accept the private key from environment variable `LITTLEHEARTS_UPDATE_KEY` (key path `-`), and fail if it does not match an expected public key file (optional last argument).
- `.github/workflows/release.yml`: a separate `sign` job, only for the public identity, `environment: release`, secret `LITTLEHEARTS_UPDATE_KEY`. No public key file: notice and do nothing. Key file but no secret: fail. It signs the Windows installer; the draft release then also gets `update.json` and `update.json.sig` (under exactly those names). Adjust the asset check. `trial/` branches must still produce a draft with two assets.
- `docs/update-signing.md`: short steps for the owner: make the key pair with `keygen` outside the repo, commit only the public key file, put the private key in the `release` environment secret (environment limited to `main`), keep a backup in a password manager, and what happens if it is lost.
- `docs/plan.md`, "Installing and updating": one line, Windows downloads, checks and installs the update itself.

## 4. Test tools in `windows/update-trial/` (Windows PowerShell 5.1)
- `try-update.ps1`: one command for the owner to try the update. Developer identity only, test relay. Base version = the higher of `VERSION` and the installed Developer version; offered version = base patch + 1. Makes a throwaway key in a new `%TEMP%` folder, builds both installers (`build-installer.ps1`), signs the offered one, quietly installs the base over the Developer copy (never uninstall, never touch data), starts the app, serves the feed on `127.0.0.1:8765` (only the three feed files) until Ctrl+C, then deletes the temp folder. Refuse to run if `LITTLEHEARTS_PUBLIC` is set. Switches: `-Tamper` (change one byte of the served installer after signing), `-Older` (offer a validly signed lower version). Print the clicks to make.
- `click-update.ps1`: drives the running Developer app with .NET UI Automation only (no mouse, keyboard or screen): open Settings from the panel (the script may start the app with `LITTLEHEARTS_OPEN=1` if it is not running), invoke "Check for updates", then "Install update" if shown, and print the status text. Read the XAML for real names; add `AutomationProperties.AutomationId` only where needed.
- `pair-test/`: a tiny console project referencing Core (link `DpapiStorage.cs`), so a paired, named state can be made without the UI. `pair <appStateDir> <partnerStateDir>`: two clients pair over the test relay with names "Update Test A" / "Update Test B". `send <partnerStateDir>`: the partner sends one short test message. `show <stateDir>`: print only paired yes/no, both test names and a short hash of the keys. No secrets or codes printed. Refuse any path containing `\LittleHearts\` (the public data folder).

## Check
Core update tests, Release build of the app (default and `LITTLEHEARTS_PUBLIC` property), `pair-test` builds, PowerShell scripts parse. `LittleHearts.Core.Tests` must pass for the filtered set. End with a short report without any absolute local paths: changed files, results, anything not done.
