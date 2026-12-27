# Brief: rebuild the WidBar panel as Fluent, matching the Windows app

Edit only `windows/widbar/WidBarWidget1.ExtensionApp/`. Do not build, commit or deploy.

The panel (flyout) imitated Apple styling. Replace it with a copy of the Windows app's own main page: `windows/LittleHearts/Views/PairedView.xaml` and the related code in `PairedView.xaml.cs`. Same hierarchy, spacing, type sizes, theme resources, styles, icons (FluentIcons.WinUI) and status presentation.

Rules:
- Stock WinUI 3 / Community Toolkit controls and theme resources only. No custom controls, styles, templates, colours, corner radii or hand-made shapes beyond what `PairedView.xaml` itself uses. Put the layout in XAML (a `UserControl`) instead of building it in C# if the widget project builds XAML, which it does (App.xaml).
- Header: avatar emoji, name, presence dot and "Little Hearts is open/closed". WidBar's SDK draws its own settings gear at the top right: add no gear, leave room for it. Private mode and Animations: stock `ToggleButton` with `FluentIcon` (EyeOff, Sparkle), tooltips and automation names, on their own row under the header if they would crowd the gear.
- Message rows exactly like the app: partner avatar + bubble with clock icon and timestamp header; own bubble + avatar with timestamp, ProgressRing while sending, clock when held, checkmark when sent. No Clear button. Private mode: partner text replaced by "<name> sent you a message." with a stock Show button.
- Bottom: no fake text box or disabled send circle. One stock button, `AccentButtonStyle`, Send icon + "Reply in Little Hearts", full width; if activation fails show a stock `InfoBar` saying to open Little Hearts from the Start menu or tray. Unpaired or no message: a plain secondary-style line.
- Size the flyout (`FlyoutHeight`) so normal content fits without clipping; a `ScrollViewer` around the messages as fallback.
- Do not rebuild the visual tree on every update: update the named elements.
- Keep the data, read tracking, taskbar preview, settings and `Log` calls unchanged.

Then list in `docs/briefs/widbar-custom-code.md` every piece of custom UI or platform code left anywhere in the widget (taskbar preview, animations, emoji glyphs, state reader, activation, deploy script), one line each: what, why no stock control does it, and the stock alternative if there is one.
