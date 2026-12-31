# 82: keep both update signing keys behind the `release` environment

`.github/workflows/release.yml`: the Windows key is read only by the `sign` job, which uses the GitHub
`release` environment (to be limited to `main`). The Mac key is read in the `mac` job, which has no
environment, so it has to be a repo-wide secret that any `trial/**` branch can read. Fix that.

Do:
1. Move the "Sign the update feed" step into its own job `sign-mac`, `environment: release`, run only when
   `public_identity == '1'` and `vars.SPARKLE_PUBLIC_KEY != ''`. `runs-on` the same as `mac`. It downloads the
   `mac` artifact, gets Sparkle's `sign_update` without building the app (`swift package resolve` with the same
   scratch path the build uses, so `macos/make-appcast.sh` finds it), mounts the disk image to give
   `make-appcast.sh` the app, and uploads `appcast.xml` as its own artifact. Keep the download URL unchanged.
2. The `mac` job no longer reads any secret and no longer uploads `appcast.xml`. Trial branches must still work.
3. `draft` needs `sign-mac` (success or skipped). If `sign-mac` ran, the draft must include `appcast.xml`.
4. `docs/update-signing.md`: add a short Mac section (Sparkle `generate_keys`; secret `SPARKLE_PRIVATE_KEY`
   in the `release` environment; repository variable `SPARKLE_PUBLIC_KEY`; password manager backup; lost key),
   and say the `release` environment must exist, limited to `main`, before anything is pushed to `main`.
   Keep the Windows steps. Plain, short.

Rules: smallest diff. Never create, read or print any key. No commits, no version change.
Report briefly in `docs/briefs/82-signing-environment-report.md`, including what you could not check.
