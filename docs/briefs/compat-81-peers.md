# Brief: modular, delta-scoped connection tests

Replace the mixed-version test (`.github/scripts/mixed-version-test.sh`, `.github/upgrade/MixedVersionTests.cs` and `.swift`) with something faster. Do not run builds or tests on this machine: GitHub runs them. Do not commit. No app code changes.

## Peers
One tiny console program per platform, holding what MixedVersionTests does now (same env variables, file handshake, timeouts, non-zero exit on failure), built against ONLY the connection module of a given source version:
- C#: `.github/compat/windows/` project referencing only `LittleHearts.Core` (no xunit). Sources for a tag come from `git archive <tag> windows/...` into a temp folder.
- Swift: `.github/compat/mac/` with its own Package.swift holding only that version's `macos/Sources/CoupleCore` as `LittleHeartsCore` plus the peer executable. The app target and Sparkle must not be built.
Peers must compile against v1.0.2, v1.0.3, v1.0.4, v1.0.5 and HEAD (check APIs with `git show`). Build each (version, platform) exactly once per run. Cache released peers with actions/cache, keyed on OS, the tag list (commit SHAs) and a hash of the peer sources; always rebuild HEAD.

## Scope
Clients are (platform, version). Releases = all `vX.Y.Z` tags, newest first; NEW = HEAD.
Default "delta" (grows 4 per release):
- NEW vs each release R, latest first: Win-Win, Mac-Mac, new Mac with old Win, new Win with old Mac. With 4 releases: 16 pairs.
- Each delta pair runs: fresh pairing with each side creating once; and upgrade in place (both sides on R with their platforms pair and stop, then the side that is NEW in this pair restarts with NEW on its saved folder; messages both ways). This includes cross-platform upgrades.
- If the relay changed since the latest release tag (`git diff --quiet <tag> HEAD -- server/` fails): also each release paired with itself (Win-Win, Mac-Mac, Mac-Win), against the HEAD relay. 12 pairs today.
"full" (one-off, on request): every unordered pair of clients including a client with itself, from releases + NEW. Today 55 = 15 Mac-Mac + 15 Win-Win + 25 Mac-Win. Fresh pairing, each side creating once when the two differ.
Messages, name/avatar and unlink as today.

## Where it runs
- Windows runner: Win-Win pairs. Mac runner: Mac-Mac and Mac-Win (Windows peer built on the Mac with dotnet, as cross-platform.sh does today).
- One script, `.github/scripts/compat-test.sh <windows|mac> <delta|full>`, run through `with-local-relay.sh`. It prints every pair as it runs, keeps going after a failed pair, prints a final line with pairs run, pairs failed, build seconds and test seconds (also into $GITHUB_STEP_SUMMARY), and exits non-zero if any failed or the pair count is zero.
- In `.github/workflows/test.yml`: its own job `connection` (matrix windows/mac, fetch-depth 0), mode `full` only when `github.ref_name == 'ci/compat-full'`, else `delta`. Remove the mixed-version step from the `upgrade` job (restore its timeout and setup-dotnet condition as before that step). Leave the other jobs alone. release.yml already calls test.yml; check nothing there needs changing.

## Docs
Update the checks paragraph of `docs/compatibility.md`: the delta scope, the relay case, how to get a full run, and that Windows peers in Mac-Win pairs run on macOS. Keep it short.

Scripts must work in Git Bash on the Windows runner and bash 3.2 on macOS (no associative arrays, no mapfile). Report what you wrote and what is unverified.
