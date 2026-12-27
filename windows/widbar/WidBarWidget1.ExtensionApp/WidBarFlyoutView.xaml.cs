using LittleHearts.Core;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;

namespace WidBarWidget1.ExtensionApp;

public sealed partial class WidBarFlyoutView : UserControl
{
    public event Action<bool>? PrivateModeChanged;
    public event Action<bool>? AnimationsChanged;
    public event Action? MessageRevealed;
    public event Action? ReplyRequested;

    public WidBarFlyoutView()
    {
        InitializeComponent();
    }

    public void UpdateView(
        string partnerName,
        string partnerAvatar,
        bool appRunning,
        bool confirmed,
        string? receivedText,
        long? receivedSentAt,
        SentMessage? sent,
        string ownAvatar,
        bool privateMode,
        bool animations,
        bool revealed)
    {
        PartnerAvatar.Text = partnerAvatar;
        MessageAvatar.Text = partnerAvatar;
        OwnMessageAvatar.Text = ownAvatar;
        PartnerNameText.Text = partnerName;
        PresenceText.Text = appRunning ? "Little Hearts is open" : "Little Hearts is closed";
        PresenceDot.Fill = (Brush)Application.Current.Resources[
            appRunning ? "SystemFillColorSuccessBrush" : "TextFillColorSecondaryBrush"];

        PrivateModeButton.IsChecked = privateMode;
        AnimationsButton.IsChecked = animations;

        var hasReceived = confirmed && receivedText is not null;
        var hasSent = confirmed && sent is not null;
        ReceivedRow.Visibility = hasReceived ? Visibility.Visible : Visibility.Collapsed;
        SentRow.Visibility = hasSent ? Visibility.Visible : Visibility.Collapsed;
        EmptyStateText.Visibility = hasReceived || hasSent ? Visibility.Collapsed : Visibility.Visible;
        EmptyStateText.Text = confirmed ? "No message yet" : "Pair in Little Hearts";

        if (hasReceived)
        {
            MessageText.Text = privateMode && !revealed
                ? $"{partnerName} sent you a message."
                : receivedText;
            ShowButton.Visibility = privateMode && !revealed ? Visibility.Visible : Visibility.Collapsed;
            MessageTimestampText.Text = receivedSentAt is long receivedTime
                ? FormatTimestamp(receivedTime)
                : string.Empty;
        }
        else
        {
            MessageText.Text = string.Empty;
            ShowButton.Visibility = Visibility.Collapsed;
            MessageTimestampText.Text = string.Empty;
        }

        if (hasSent && sent is not null)
        {
            SentMessageText.Text = sent.Text;
            SentTimestampText.Text = FormatTimestamp(sent.SentAt);
            var sending = sent.Status == SendStatus.Sending;
            SendingRing.IsActive = sending;
            SendingRing.Visibility = sending ? Visibility.Visible : Visibility.Collapsed;
            SentStatusIcon.Visibility = sending ? Visibility.Collapsed : Visibility.Visible;
            SentStatusIcon.Icon = sent.Status switch
            {
                SendStatus.Sent => FluentIcons.Common.Icon.Checkmark,
                SendStatus.Held => FluentIcons.Common.Icon.Clock,
                SendStatus.Error => FluentIcons.Common.Icon.ErrorCircle,
                _ => FluentIcons.Common.Icon.Warning
            };
            OutgoingStatusText.Text = sent.Status switch
            {
                SendStatus.Sending => "Sending",
                SendStatus.Sent => "Sent",
                SendStatus.Held => "Holding your message",
                _ => "Couldn't send"
            };
        }
        else
        {
            SentMessageText.Text = string.Empty;
            SentTimestampText.Text = string.Empty;
            SendingRing.IsActive = false;
            SendingRing.Visibility = Visibility.Collapsed;
            SentStatusIcon.Visibility = Visibility.Collapsed;
            OutgoingStatusText.Text = string.Empty;
        }
    }

    public void SetActivationFailed(bool failed)
    {
        ActivationInfoBar.IsOpen = failed;
        ActivationInfoBar.Visibility = failed ? Visibility.Visible : Visibility.Collapsed;
    }

    private static string FormatTimestamp(long time)
    {
        try
        {
            return DateTimeOffset.FromUnixTimeMilliseconds(time).ToLocalTime().ToString("MMM d, h:mm tt");
        }
        catch (ArgumentOutOfRangeException)
        {
            return string.Empty;
        }
    }

    private void OnPrivateModeClick(object sender, RoutedEventArgs args) =>
        PrivateModeChanged?.Invoke(PrivateModeButton.IsChecked == true);

    private void OnAnimationsClick(object sender, RoutedEventArgs args) =>
        AnimationsChanged?.Invoke(AnimationsButton.IsChecked == true);

    private void OnShowClick(object sender, RoutedEventArgs args) => MessageRevealed?.Invoke();

    private void OnReplyClick(object sender, RoutedEventArgs args) => ReplyRequested?.Invoke();
}
