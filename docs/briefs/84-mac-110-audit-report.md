# Mac 1.1.0 audit

## Feature checklist

**Menu bar and menu**
- Launch the app: it starts the relay connection and shows the partner avatar with the current message, or avatar only when configured; right-click the item to open the menu.
- Click the menu bar item: the popover opens; click again or outside it to close.
- Right-click and choose **Open**: open the popover.
- Right-click and choose **Settings…** or press Command-Comma: open Settings while paired; Settings is hidden when unpaired.
- Right-click and choose **Check for Updates…**: open the update window and check GitHub/Sparkle for an update.
- Right-click and choose **Private mode**: toggle private display, hiding message text and using the avatar-only heart badge for a message.
- Right-click and choose **Quit**: quit the app.
- Use the Edit menu or Command-X/C/V/A in a text field: cut, copy, paste, or select all.
- Receive a new message while the menu bar item is visible: play the selected animation; when the popover is open, skip the incoming animation.

**First run and pairing**
- Choose **Create code**: show a six-character code, expiry, and copy and refresh controls.
- Choose **Copy code**: put the formatted code on the clipboard and announce “Copied”.
- Choose **Refresh code** or leave the screen open until expiry: request a new code.
- Choose **Cancel**: abandon the pairing attempt and return to first run.
- Choose **Enter code**, type/paste a code, then choose **Connect**: join a valid code; invalid codes show “Code not valid”.
- On the compare screen, compare the four emoji and choose **Confirm pair**: confirm; choose **They don't match** or **Start over**: cancel and return to first run.
- Once both confirm, complete **About you** with avatar/name and **Continue**, or choose **Skip**: save the profile and open the paired view.
- If pairing fails, expires, is cancelled remotely, or the connection drops: show the corresponding inline error and allow retry/return actions.

**Paired panel**
- Open the panel: see partner avatar/name, partner presence, latest received message and time, last sent message and status, reply field, and clear/settings controls.
- Click **Clear**: remove the displayed message.
- Type a reply and press Return or click **Send**: send up to 150 characters; Shift-Return inserts a line break; show sending, sent, held, or error status.
- Receive a valid newer message: replace the current received message, save valid profile fields, acknowledge it, show its timestamp, and play the selected animation.
- Receive an invalid, duplicate, or older message: do not replace the displayed message; acknowledge a decryptable dropped message.
- Lose pairing or receive unlink: clear pair data and return to first run; **Unlink partner…** asks for confirmation that unlinking cannot be undone.

**Settings window**
- Open **Your profile**: change your name/avatar; **Remove emoji** clears the avatar; **Save** applies changes and **Cancel** discards them.
- Open **Edit partner**: change local partner name/avatar and the name/avatar visibility choices; save or cancel.
- Choose auto-clear **Never**, **After 1 hour**, **After 8 hours**, or **After 24 hours**: set message clearing time.
- Toggle **Notifications**: enable/disable native notifications; toggle **Hide message** or **Hide partner name** to redact notification content; permission denial shows the macOS settings notice.
- Choose **Test notification**: deliver a test notification using current preferences; choose **Open Mac settings** to open system notification settings when offered.
- Change menu bar display to **Avatar only** or **Avatar and message**, width, avatar circle/color, or related appearance settings: update menu bar presentation.
- Change animation selection or random-set inclusion: update incoming animation behavior; click an animation preview to test it.
- Toggle **Start at login** or **Show in Dock**: update launch/Dock behavior.
- Choose **Uninstall…**: review files and pairing retention, then cancel or confirm **Move to Trash**.
- Choose **Check for updates**: show checking, up-to-date, available, download/install, or failure state; choose **Update**, **Cancel**, or **View latest release** as offered.
- Choose **Send log…**: export the local diagnostic log; errors and support/pairing information are shown inline where applicable.
- Close Settings or lose pairing: close the Settings window.

**Notifications and errors**
- Receive a message with notifications enabled and allowed: show a native notification using the selected redaction settings; click it to open the panel.
- Encounter connection, pairing, save, or update errors: show the corresponding inline notice (“Connection error”, “Pairing dropped. Please try again.”, “Could not save pairing/message”, “Update needed”, or code/server-full errors).

## Likely bugs

No confirmed user-visible Mac defects found in the inspected code.

## Release notes check

- The notes say **Check for updates** downloads and installs the next version for both apps. Mac does this only when the bundle has a configured Sparkle feed/public key and the app bundle plus containing folder are writable; otherwise it reports failure and offers the latest release page. The qualification is absent from the release notes.
- The notes omit the Mac menu bar’s **Check for Updates…** entry and paired Settings **Check for updates** flow introduced since `v1.0.5`.
- The Mac known issue that manual 1.1.0 installation may show unsigned-app warnings and the Trash data note are represented. No other unsupported Mac or relay claims found in the release notes.
