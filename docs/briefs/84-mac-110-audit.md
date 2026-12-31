# Brief: audit the Mac app before 1.1.0 ships

Read-only. Change no source files. Write only `docs/briefs/84-mac-110-audit-report.md`.

Read `docs/plan.md`, `docs/releases/1.1.0.md`, `shared/protocol.md`, everything in `macos/Sources`, and the client-facing parts of `server/src`.

The report has three parts, short and in plain sentences:
1. **Feature checklist.** Every thing a person can see or do in the Mac app (each screen, button, switch, menu item, shortcut, message state, notification, animation, error message), grouped by screen, one line each: how to trigger it and what should happen. This is used for a hand test.
2. **Likely bugs.** Real defects only, with `file:line` and the steps that trigger them. Say for each whether it is new since tag `v1.0.5`. No style notes.
3. **Release notes check.** Anything in `docs/releases/1.1.0.md` about the Mac or relay that the code does not support, or a user-visible Mac or relay change since `v1.0.5` that the notes leave out.

Do not run network servers. GitHub's tests already passed on this commit.
