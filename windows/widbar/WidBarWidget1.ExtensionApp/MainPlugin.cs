using System.Text.Json;
using CommunityToolkit.WinUI.Controls;
using FluentIcons.WinUI;
using LittleHearts.Core;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Controls.Primitives;
using Microsoft.UI.Xaml.Media;
using WidBar.SDK;

namespace WidBarWidget1.ExtensionApp;

public sealed class MainPlugin : WidgetPluginBase, IConfigurableWidgetPlugin, IWidgetFlyoutLifecycle
{
    private WidgetSettings settings = new();
    private LittleHeartsState? state;
    private WidgetPreview? preview, sample;
    private StackPanel? flyout;
    private string? observedId, readId;
    private bool loaded, unread, revealed, flyoutOpen;
    // Animation and error notes only; never message text or names.
    private void Log(string text)
    {
        try
        {
            if (Context != null)
                File.AppendAllText(DataFile("widget.log"), $"{DateTime.Now:O} {text}\n");
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { }
    }
    private string DataFile(string name) => Path.Combine(Context.DataDirectory, name);
    private LittleHeartsState.Data Data => state?.Current ?? new();
    private string PartnerName => Data.Profile is { Name: not "Partner" } p && !string.IsNullOrWhiteSpace(p.Name) ? p.Name : !string.IsNullOrWhiteSpace(Data.PartnerName) ? Data.PartnerName : "Partner";
    private string Avatar => Data.PartnerAvatarOverride == "" || Crypto.IsValidAvatar(Data.PartnerAvatarOverride) ? Data.PartnerAvatarOverride! : Crypto.IsValidAvatar(Data.PartnerAvatar) ? Data.PartnerAvatar! : new AppSettings().Avatar;
    private string Message => Data.Confirmed ? Data.Received?.Text ?? "" : "";
    private bool ShowWords => !settings.PrivateMode && settings.Style == "Show message" && (unread || !settings.HideTextAfterReading) && Message.Length > 0;
    public override string Id => WindowsBuildIdentity.Current.WidBarPluginId;
    public override string Name => WindowsBuildIdentity.Current.DisplayName;
    public override int PreviewLogicalWidth => ShowWords ? settings.Width : 56;
    public override int FlyoutWidth => 360;
    public override int FlyoutHeight => 440;
    public override async Task InitializeAsync(IWidgetContext context)
    {
        settings = WidgetSettings.FromJson(context.SettingsJson);
        await base.InitializeAsync(context);
        try
        {
            readId = File.ReadAllText(DataFile("last-read.txt"));
        }
        catch (IOException) { }
        catch (UnauthorizedAccessException) { }
        LoadToggles();
        context.PreviewVisibilityChanged += VisibilityChanged;
        state = new LittleHeartsState(Microsoft.UI.Dispatching.DispatcherQueue.GetForCurrentThread());
        state.Changed += StateChanged;
    }
    private void LoadToggles()
    {
        try
        {
            var saved = JsonSerializer.Deserialize<Toggles>(File.ReadAllText(DataFile("toggles.json")));
            if (saved != null)
            {
                settings.PrivateMode = saved.PrivateMode;
                settings.Animations = saved.Animations;
            }
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or JsonException) { }
    }
    private void SaveToggles()
    {
        try
        {
            Directory.CreateDirectory(Context.DataDirectory);
            File.WriteAllText(DataFile("toggles.json"), JsonSerializer.Serialize(new Toggles { PrivateMode = settings.PrivateMode, Animations = settings.Animations }));
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { }
    }
    private void StateChanged()
    {
        LoadToggles();
        var id = Data.Confirmed ? Data.Received?.Id : null;
        var arrival = id != null && id != readId && (!loaded || id != observedId);
        unread = id != null && id != readId;
        observedId = id;
        loaded = true;
        if (arrival)
            revealed = false;

        Log($"state arrival={arrival} unread={unread} flyoutOpen={flyoutOpen} preview={preview != null} loaded={preview?.IsLoaded}");
        if (flyoutOpen && id != null)
            MarkRead();
        Update(arrival);
    }
    private void MarkRead()
    {
        if (observedId == null)
            return;
        readId = observedId;
        unread = false;
        try
        {
            Directory.CreateDirectory(Context.DataDirectory);
            File.WriteAllText(DataFile("last-read.txt"), readId);
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { }
    }
    public override UIElement CreatePreviewContent()
    {
        preview = new WidgetPreview(Avatar, Log);
        Update();
        return preview;
    }
    public UIElement CreateSettingsContent(IWidgetSettingsContext context)
    {
        var draft = WidgetSettings.FromJson(context.SettingsJson);
        draft.PrivateMode = settings.PrivateMode;
        draft.Animations = settings.Animations;
        var panel = new StackPanel { Spacing = 12, Padding = new Thickness(8) };
        sample = new WidgetPreview(Avatar, Log) { Height = 40, HorizontalAlignment = HorizontalAlignment.Center };
        panel.Children.Add(new TextBlock { Text = "Live preview", FontWeight = Microsoft.UI.Text.FontWeights.SemiBold });
        panel.Children.Add(sample);
        var styles = new ComboBox { MinWidth = 180 };
        styles.Items.Add("Icon and message");
        styles.Items.Add("Icon only");
        styles.SelectedIndex = draft.Style == "Icon only" ? 1 : 0;
        var width = new NumberBox { Minimum = 120, Maximum = 320, Value = draft.Width, Width = 160, SmallChange = 4, SpinButtonPlacementMode = NumberBoxSpinButtonPlacementMode.Inline };
        var scroll = new ComboBox { MinWidth = 180 };
        foreach (var option in new[] { "Steady", "Soft", "Loop" })
            scroll.Items.Add(option);
        scroll.SelectedItem = draft.ScrollStyle;
        var repeat = new ToggleSwitch { IsOn = draft.RepeatScroll };
        var hide = new ToggleSwitch { IsOn = draft.HideTextAfterReading };
        var privacy = new ToggleSwitch { IsOn = draft.PrivateMode };
        var animations = new ToggleSwitch { IsOn = draft.Animations };
        void Save()
        {
            draft.Style = styles.SelectedIndex == 1 ? "Icon only" : "Show message";
            if (!double.IsNaN(width.Value))
                draft.Width = Math.Clamp((int)Math.Round(width.Value), 120, 320);
            draft.ScrollStyle = scroll.SelectedItem?.ToString() ?? "Steady";
            draft.RepeatScroll = repeat.IsOn;
            draft.HideTextAfterReading = hide.IsOn;
            draft.PrivateMode = privacy.IsOn;
            draft.Animations = animations.IsOn;
            settings = draft;
            SaveToggles();
            width.IsEnabled = hide.IsEnabled = draft.Style == "Show message" && !draft.PrivateMode;
            scroll.IsEnabled = repeat.IsEnabled = width.IsEnabled && draft.Animations;
            context.SaveSettings(draft.ToJson());
            context.RequestPreviewRefresh();
            Update();
        }
        styles.SelectionChanged += (_, _) => Save();
        width.ValueChanged += (_, _) => Save();
        scroll.SelectionChanged += (_, _) => Save();
        repeat.Toggled += (_, _) => Save();
        hide.Toggled += (_, _) => Save();
        privacy.Toggled += (_, _) => Save();
        animations.Toggled += (_, _) => Save();
        panel.Children.Add(new SettingsCard { Header = "Taskbar style", HeaderIcon = new FluentIcon { Icon = FluentIcons.Common.Icon.Grid }, Content = styles });
        panel.Children.Add(new SettingsCard { Header = "Width", Content = width });
        panel.Children.Add(new SettingsCard { Header = "Scroll style", Content = scroll });
        panel.Children.Add(new SettingsCard { Header = "Repeat scrolling", Content = repeat });
        panel.Children.Add(new SettingsCard { Header = "Hide text after reading", Content = hide });
        panel.Children.Add(new SettingsCard { Header = "Private mode", Content = privacy });
        panel.Children.Add(new SettingsCard { Header = "Animations", Content = animations });
        Update();
        return panel;
    }
    public override void OnSettingsDraftChanged(string json)
    {
        var saved = WidgetSettings.FromJson(json);
        saved.PrivateMode = settings.PrivateMode;
        saved.Animations = settings.Animations;
        settings = saved;
        Update();
    }
    public override UIElement CreateFlyoutContent()
    {
        flyout = new StackPanel { Padding = new Thickness(14), Spacing = 10 };
        RenderFlyout();
        return flyout;
    }
    private static Brush Brush(string name) => (Brush)Application.Current.Resources[name];
    private void RenderFlyout()
    {
        if (flyout == null)
            return;
        flyout.Children.Clear();
        var header = new Grid { ColumnSpacing = 8, Margin = new Thickness(0, 0, 40, 0) };
        header.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        header.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        header.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        header.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        header.Children.Add(new TextBlock { Text = Avatar, FontSize = 32, VerticalAlignment = VerticalAlignment.Center });
        var who = new StackPanel();
        who.Children.Add(new TextBlock { Text = PartnerName, FontSize = 16, FontWeight = Microsoft.UI.Text.FontWeights.SemiBold });
        who.Children.Add(new TextBlock { Text = LittleHeartsState.Running() ? "Little Hearts is open" : "Little Hearts is closed", FontSize = 11, Foreground = Brush("TextFillColorSecondaryBrush") });
        Grid.SetColumn(who, 1);
        header.Children.Add(who);
        ToggleButton MakeToggle(FluentIcons.Common.Icon icon, string label, bool value, int column, Action<bool> change)
        {
            var button = new ToggleButton { Content = new FluentIcon { Icon = icon, FontSize = 16 }, IsChecked = value, CornerRadius = new CornerRadius(20), MinWidth = 36, Padding = new Thickness(7) };
            Microsoft.UI.Xaml.Automation.AutomationProperties.SetName(button, label);
            ToolTipService.SetToolTip(button, label);
            Grid.SetColumn(button, column);
            button.Click += (_, _) => { change(button.IsChecked == true); SaveToggles(); Update(); };
            return button;
        }
        header.Children.Add(MakeToggle(FluentIcons.Common.Icon.EyeOff, "Private mode", settings.PrivateMode, 2, value => { settings.PrivateMode = value; revealed = false; }));
        header.Children.Add(MakeToggle(FluentIcons.Common.Icon.Sparkle, "Animations", settings.Animations, 3, value => settings.Animations = value));
        flyout.Children.Add(header);
        if (!Data.Confirmed)
            flyout.Children.Add(new TextBlock { Text = "Pair in Little Hearts", Margin = new Thickness(0, 10, 0, 10) });
        else
        {
            if (Data.Received != null)
            {
                var content = new StackPanel { Spacing = 6 };
                content.Children.Add(new TextBlock { Text = settings.PrivateMode && !revealed ? $"{PartnerName} sent you a message." : Message, TextWrapping = TextWrapping.Wrap });
                if (settings.PrivateMode && !revealed)
                {
                    var show = new Button { Content = "Show", HorizontalAlignment = HorizontalAlignment.Left };
                    show.Click += (_, _) => { revealed = true; RenderFlyout(); };
                    content.Children.Add(show);
                }
                AddBubble(Avatar, content, Data.ReceivedAt ?? Data.Received.SentAt, false, null);
            }
            if (Data.LastSent is { } sent)
            {
                var status = sent.Status switch
                {
                    SendStatus.Sending => "Sending",
                    SendStatus.Held => "Waiting",
                    SendStatus.Sent => "✓",
                    _ => "Not sent"
                };
                AddBubble(Data.Settings?.Avatar ?? new AppSettings().Avatar, new TextBlock { Text = sent.Text, TextWrapping = TextWrapping.Wrap }, sent.SentAt, true, status);
            }
        }
        var row = new Grid { ColumnSpacing = 8 };
        row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        var action = new Button { Content = "Write a little note…", HorizontalAlignment = HorizontalAlignment.Stretch, HorizontalContentAlignment = HorizontalAlignment.Left };
        var hint = new TextBlock { Text = "Open Little Hearts from the Start menu or tray", TextWrapping = TextWrapping.Wrap, Visibility = Visibility.Collapsed, FontSize = 11 };
        action.Click += (_, _) => { if (!LittleHeartsState.Activate()) hint.Visibility = Visibility.Visible; };
        row.Children.Add(action);
        var send = new Button { Content = "↑", IsEnabled = false, CornerRadius = new CornerRadius(20), MinWidth = 36 };
        Grid.SetColumn(send, 1);
        row.Children.Add(send);
        flyout.Children.Add(row);
        flyout.Children.Add(hint);
    }
    private void AddBubble(string avatar, UIElement content, long time, bool mine, string? status)
    {
        var row = new Grid { ColumnSpacing = 8 };
        row.ColumnDefinitions.Add(new ColumnDefinition { Width = mine ? new GridLength(1, GridUnitType.Star) : GridLength.Auto });
        row.ColumnDefinitions.Add(new ColumnDefinition { Width = mine ? GridLength.Auto : new GridLength(1, GridUnitType.Star) });
        var face = new TextBlock { Text = avatar, FontSize = 24 };
        var bubble = new Border { Background = Brush("CardBackgroundFillColorSecondaryBrush"), CornerRadius = new CornerRadius(14), Padding = new Thickness(12), Child = new ScrollViewer { MaxHeight = 100, VerticalScrollBarVisibility = ScrollBarVisibility.Auto, Content = content } };
        Grid.SetColumn(face, mine ? 1 : 0);
        Grid.SetColumn(bubble, mine ? 0 : 1);
        row.Children.Add(face);
        row.Children.Add(bubble);
        flyout!.Children.Add(row);
        string date;
        try
        {
            date = DateTimeOffset.FromUnixTimeMilliseconds(time).ToLocalTime().ToString("t");
        }
        catch (ArgumentOutOfRangeException) { date = ""; }
        flyout.Children.Add(new TextBlock { Text = date + (status == null ? "" : "  " + status), FontSize = 11, Foreground = Brush("TextFillColorSecondaryBrush"), HorizontalAlignment = mine ? HorizontalAlignment.Right : HorizontalAlignment.Left, Margin = new Thickness(mine ? 0 : 38, 0, mine ? 38 : 0, 0) });
    }
    public void OnFlyoutShown()
    {
        Log("flyout shown");
        flyoutOpen = true;
        revealed = false;
        MarkRead();
        Update();
    }
    public void OnFlyoutHidden()
    {
        Log("flyout hidden");
        flyoutOpen = false;
        revealed = false;
    }
    private void VisibilityChanged(object? sender, bool visible)
    {
        Log($"preview visible={visible}");
        preview?.SetActive(visible);
    }
    private void Update(bool arrival = false)
    {
        foreach (var view in new[] { preview, sample })
            if (view != null)
            {
                view.SetAvatar(Avatar);
                view.SetAnimations(settings.Animations);
                view.SetState(settings.PrivateMode ? "" : Message, unread, settings.Style, settings.HideTextAfterReading, settings.ScrollStyle, settings.RepeatScroll, arrival && settings.Animations);
            }
        sample?.SetWidth(PreviewLogicalWidth);
        RenderFlyout();
        Context?.RequestPreviewRefresh();
    }
    public override ValueTask DisposeAsync()
    {
        if (Context != null)
            Context.PreviewVisibilityChanged -= VisibilityChanged;
        state?.Dispose();
        preview?.SetActive(false);
        sample?.SetActive(false);
        return ValueTask.CompletedTask;
    }
    private sealed class Toggles
    {
        public bool PrivateMode
        {
            get; set;
        }
        public bool Animations { get; set; } = true;
    }
    private sealed class WidgetSettings
    {
        public string Style { get; set; } = "Show message"; public int Width { get; set; } = 188; public string ScrollStyle { get; set; } = "Steady"; public bool RepeatScroll
        {
            get; set;
        }
        public bool HideTextAfterReading { get; set; } = true; public bool PrivateMode
        {
            get; set;
        }
        public bool Animations { get; set; } = true;
        public static WidgetSettings FromJson(string? json)
        {
            try
            {
                var s = string.IsNullOrWhiteSpace(json) ? new() : JsonSerializer.Deserialize<WidgetSettings>(json) ?? new();
                if (s.Style != "Show message" && s.Style != "Icon only")
                    s.Style = s.Style == "None" ? "Icon only" : "Show message";
                if (s.ScrollStyle != "Steady" && s.ScrollStyle != "Soft" && s.ScrollStyle != "Loop")
                    s.ScrollStyle = "Steady";
                s.Width = Math.Clamp(s.Width, 120, 320);
                return s;
            }
            catch (JsonException) { return new(); }
        }
        public string ToJson() => JsonSerializer.Serialize(this);
    }
}
