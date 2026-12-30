# Report: Windows "Install update" button

Built by Codex, reviewed, fixed and tested on XPS with the Developer identity, a local feed and the test relay.

- Changes: trial identity removed; installer deleted after updating; releases fallback; release workflow signs `update.json`; steps for the key in `docs/update-signing.md`; test tools in `windows/update-trial/`.
- Core tests with the test relay: 155 passed. Avatar tests: 15 passed.
- Installed app, button invoked through UI Automation: tampered download refused, older version not offered, 1.0.5 updated to 1.0.6 and reopened.
- Paired test profile after the update: still paired, same keys, a message arrived and was acknowledged.
- Not tested: the release workflow on GitHub, a real signing key, a public-identity update, the Mac.
