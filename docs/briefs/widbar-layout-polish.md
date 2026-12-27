# Brief: layout and polish for the WidBar panel and settings

Edit only `windows/widbar/WidBarWidget1.ExtensionApp/`. Do not build, commit or deploy. Stock WinUI 3 / Community Toolkit controls, XAML, theme resources and type styles only. The owner judged the current panel unprofessional: content touches the edges, toggles float on their own row, bubbles are lopsided, and there is a large empty area at the bottom. Be careful about alignment and use one 4 px spacing rhythm.

Reference: the app's page is `windows/LittleHearts/Pages/PairedPage.xaml` (20 px padding, 380 px wide, height fits content) around `Views/PairedView.xaml`.

## Panel (`WidBarFlyoutView`)
- Root padding `20,8,20,20`. `FlyoutWidth` 380.
- Height fits the content: `FlyoutHeight` returns the view's measured desired height (measure with the flyout width and infinite height; clamp 200..600; sensible fallback before the view exists). Remeasure after every update. Check the SDK for any supported resize call.
- Header: avatar, name and presence only, vertically centred on one row about 44 px high so the SDK's gear (drawn over the top right, centre about 28 px from the top) lines up with it; keep its space clear.
- A `DividerStrokeColorDefaultBrush` 1 px line under the header, full width, like the app.
- Messages: partner row has a right margin equal to the avatar column (40), own row the same on the left, so both bubbles are equally wide and mirror each other. Avatars centred in their 32 px column, aligned to the bubble top. Bubble padding 12, radius from `OverlayCornerRadius`. Time and status in `CaptionTextBlockStyle`, body in `BodyTextBlockStyle`; keep icons 14–16 and vertically centred with their text.
- Reply button full width.
- Footer under it: the two `ToggleButton`s side by side, equal width, each icon + label ("Private mode", "Animations").
- Hidden rows must leave no gap; no fixed MaxHeight that causes blank space.

## Settings (`MainPlugin.CreateSettingsContent`)
Move it to a XAML `UserControl` with the standard Windows settings layout: section header style, `SettingsCard`s with 4 px spacing, each with header, short description and Fluent header icon, controls right-aligned with consistent width, live preview in its own card. Same settings and behaviour.

Keep data, read tracking, taskbar preview and `Log` calls unchanged. Append to `docs/briefs/widbar-custom-code.md` anything custom you had to add (ideally nothing). Report in 6 lines at most.
