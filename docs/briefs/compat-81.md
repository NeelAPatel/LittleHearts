# Brief: versions stay connected (81)

Goal: after 1.1.0, one partner may update Little Hearts (Mac or Windows) and/or the WidBar widget while the other does not. The pairing and messages must keep working, and GitHub must fail on a break. Keep it small. No app behaviour changes.

Work only in this worktree. Never touch the installed "Little Hearts" app or its data, never contact a non-local relay, never deploy. Do not commit.

## 1. Live mixed-version test
The existing `.github/scripts/upgrade-test.sh` upgrades BOTH peers, so old-against-new is never tested. Add it, in the same style (test file copied into each release tag's source and into the current source, using only the public API every release since 1.0.2 has).

Two processes run at the same time against the local relay (`.github/scripts/with-local-relay.sh`), one from the tag, one from HEAD, coordinating through files in a temp folder, like `cross-platform.sh`. Build both trees before starting either. Every wait has a timeout, and a failure in one side must fail the script.

Scenarios, for every `vX.Y.Z` tag:
- old creates the code, new joins; messages both ways.
- new creates, old joins; messages both ways.
- old + old pair and stop; one side restarts with new code on the same saved folder while the other stays old; messages both ways. Do it once for the creator upgrading and once for the joiner.
Also exchange name and avatar where the released API allows, and unlink from the new side in one scenario and from the old side in another, checking the other side returns to unpaired.

Platforms: Windows old/new on the Windows runner; Mac old/new on the Mac runner; and on the Mac runner also old Mac with new Windows Core and old Windows Core with new Mac (the pair-new scenarios are enough for cross-platform). Extend the `upgrade` job in `.github/workflows/test.yml` (release.yml calls it already).

## 2. Saved data the WidBar widget reads
The widget (branch `feature/77-widbar-widget`, not merged; see `git show feature/77-widbar-widget:windows/widbar/WidBarWidget1.ExtensionApp/LittleHeartsState.cs`) decrypts the app's `state.dat` and deserializes these case-sensitive properties: Confirmed, Received, ReceivedAt, LastSent, PartnerName, PartnerAvatar, PartnerAvatarOverride, Profile, Settings.Avatar, including the nested properties of those Core types that it displays. Add a Core test that writes real state through `CoupleClient` and asserts those names and JSON types against a frozen expectation (literal JSON names, not `nameof`, not the Core types), so renaming or retyping one fails. It runs in the normal Core tests.

## 3. The rule
Add `docs/compatibility.md`, short and plain. Cover:
- Any released version from 1.0.2 on must stay able to pair and message with any newer one, either platform. A break needs Neel's approval first and is only for security.
- Protocol `v` stays 1. New JSON fields are optional; never remove, rename or retype a field, or change keys, encryption or authenticated data.
- A new frame type or feature is used only after the other end says it supports it (today: `"profile":true` from the relay). A feature that needs the partner's app must be advertised by the partner, inside encryption.
- The relay deploys before an app that needs it, and keeps accepting every released client. Never reset or move its stored links; never change the relay URL or a build identity (data folder) without migrating.
- Saved data: only add fields; new code reads every old format. List the widget's fields as frozen. A newer widget must cope with fields an older app has not written.
- What the automated checks cover and what they do not: installers and the in-app updaters, the widget's own UI (unmerged), the deployed relay, downgrades.
Link it from `AGENTS.md` (one line), add one pointer line in `shared/protocol.md`, and in `docs/plan.md` replace the "Proposed, not decided (25 December 2026)" bullet with a one-line decided rule (30 December 2026, Neel asked that updating one side keeps the connection) pointing to the doc.

## Report
Files changed, what you could run and its real result, and anything unrun. `git worktree add` and network may be blocked in your sandbox; say so instead of working around it. Run `.github/scripts/format.sh windows` if you can.
