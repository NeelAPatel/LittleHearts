# Brief: end-to-end clickable mockup of the WidBar widget

Write only `mockup/widbar-e2e/index.html` (one self-contained file, no dependencies, no network). Do not touch app or widget code. No commit. Then write 10 lines at most in `docs/briefs/widbar-e2e-mockup-report.md`.

Reuse the motion and timings of `mockup/widbar-motion/index.html` and `windows/widbar/WidBarWidget1.ExtensionApp/WidgetPreview.cs`: heart 🩷 pop 350 ms on the avatar's top-right; envelope ✉️ slides in 250 ms, sweeps left to right 1350 ms revealing the text behind it, fades 250 ms; long text scrolls once at 40 px/s; heart pulses 5 times at most.

The reader is the owner, deciding how the widget should look before anything is built. Plain words, little explanation, no jargon.

## Page
Windows 11 Fluent look, dark and light switch, fits 1000x700 and up. Avatar 🐻, partner name "Sam", dummy messages only (one short, one long).

**A. Live demo** (top): a mock Windows 11 taskbar (48 px) with the widget at true size plus a 2.5x copy in sync. Clicking the widget opens the panel above it (slides up), click again or outside closes. Buttons: New message, Open/close, Slow motion, Little Hearts closed, Reset. All settings in B and C change this demo at once.

**B. Panel** (the flyout, 360 px wide): avatar and name; latest message with time; "You: …" last sent message with status (Sent / Waiting); button "Reply in Little Hearts" (shows a small mock of the app window opening); quick toggles "Private mode" and "Animations"; a gear that opens settings.

**C. Widget settings** (WidBar style: live preview card, then one card per setting): Taskbar style (Icon only / Icon and message); Private mode; Animations; Width 120–320 (default 188); Scroll style (Steady / Soft / Loop); Repeat scrolling; Hide text after reading (default on). Disable and dim what does not apply.

**D. Storyboard** (below): a grid of static true-design frames, each captioned in a few words, for BOTH "Icon and message" and "Icon only": idle/read; new message step by step (heart, envelope, reveal, long text scrolling); unread resting; second message while unread; panel open (marks read); after closing; private mode unread (taskbar shows avatar and heart, never text; panel hides the text behind a "Show" button); animations off; no message yet; Little Hearts not running ("Open Little Hearts" in panel).

**E. Later, not in the prototype**: one frame of the panel with a reply box and Send, clearly labelled "needs an app update".

Private mode and animations off must work in the live demo. Honour `prefers-reduced-motion`. Check the page in headless Chrome if you can (launch only with `--disable-features=AutofillAiWalletPrivatePasses,AutofillAmbientAutofill`).
