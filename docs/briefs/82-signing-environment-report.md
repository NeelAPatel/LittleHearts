# 82 signing environment report

Moved Mac appcast signing to `sign-mac`, which uses the `release` environment, runs only for public builds with `SPARKLE_PUBLIC_KEY` set, and uploads `appcast.xml` separately. The Mac build no longer uses the private key or includes the appcast artifact. The draft waits for the signing job and requires its appcast when it ran. The appcast download URL is unchanged.

Added the Mac key setup and recovery steps to `docs/update-signing.md`, including the requirement to configure `release` for `main` before pushing to `main`.

Could not check: a GitHub Actions run, environment protection rules, or whether the repository secrets and variable are configured. No key was created, read, or printed. No commit or version change was made.
