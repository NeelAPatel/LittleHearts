using System.Text.Json;
using LittleHearts.Core;
using Xunit;

public class WidgetStateContractTests
{
    [RelayFact]
    public async Task ClientWritesWidgetFieldsWithFrozenNamesAndTypes()
    {
        var folder = Path.Combine(Path.GetTempPath(), "littlehearts-widget-test-" + Guid.NewGuid());
        Directory.CreateDirectory(folder);
        try
        {
            var path = Path.Combine(folder, "state.dat");
            var relay = new Uri(Environment.GetEnvironmentVariable("LITTLEHEARTS_TEST_RELAY")!);
            await using var a = new CoupleClient(relay, new AtomicFileStorage(path, b => b, b => b));
            await using var b = new CoupleClient(relay, new AtomicFileStorage(Path.Combine(folder, "peer", "state.dat"), bytes => bytes, bytes => bytes));
            await a.StartAsync();
            await b.StartAsync();
            await Until(() => a.Online && b.Online);
            await a.CreateAsync();
            await Until(() => a.Code is not null);
            await b.JoinAsync(a.Code!);
            await Until(() => a.State == ClientState.Comparing && b.State == ClientState.Comparing);
            await a.ConfirmAsync();
            await b.ConfirmAsync();
            await Until(() => a.State == ClientState.Paired && b.State == ClientState.Paired);
            await a.CompleteAboutYouAsync("Alice", "A");
            await b.CompleteAboutYouAsync("Bob", "B");
            await Until(() => a.PartnerName == "Bob" && a.PartnerOwnAvatar == "B");
            await a.SetProfileAsync(new PartnerProfile("Nickname", "C"));
            await a.SetSettingsAsync(new AppSettings(Avatar: "A"));
            await a.SendMessageAsync("outgoing");
            await b.SendMessageAsync("incoming");
            await Until(() => a.Received?.Text == "incoming" && a.Outgoing is null);
            // Serialize after the receive and delivery callbacks have finished writing.
            await a.SetProfileAsync(new PartnerProfile("Nickname", "C"));
            using var json = JsonDocument.Parse(await File.ReadAllBytesAsync(path));
            var root = json.RootElement;
            Kind(root, "Confirmed", JsonValueKind.True);
            Kind(root, "ReceivedAt", JsonValueKind.Number);
            Kind(root, "PartnerName", JsonValueKind.String);
            Kind(root, "PartnerAvatar", JsonValueKind.String);
            Kind(root, "PartnerAvatarOverride", JsonValueKind.String);
            var received = Kind(root, "Received", JsonValueKind.Object);
            Kind(received, "Id", JsonValueKind.String);
            Kind(received, "Text", JsonValueKind.String);
            Kind(received, "SentAt", JsonValueKind.Number);
            var sent = Kind(root, "LastSent", JsonValueKind.Object);
            Kind(sent, "Id", JsonValueKind.String);
            Kind(sent, "Text", JsonValueKind.String);
            Kind(sent, "SentAt", JsonValueKind.Number);
            Kind(sent, "Status", JsonValueKind.Number);
            var profile = Kind(root, "Profile", JsonValueKind.Object);
            Kind(profile, "Name", JsonValueKind.String);
            // Older saves hold the partner emoji here; the app now writes it as null.
            Assert.True(profile.TryGetProperty("Avatar", out var legacy), "Missing widget field Avatar");
            Assert.True(legacy.ValueKind is JsonValueKind.String or JsonValueKind.Null);
            var settings = Kind(root, "Settings", JsonValueKind.Object);
            Kind(settings, "Avatar", JsonValueKind.String);
        }
        finally { Directory.Delete(folder, recursive: true); }
    }

    private static JsonElement Kind(JsonElement parent, string name, JsonValueKind expected)
    {
        Assert.True(parent.TryGetProperty(name, out var value), $"Missing widget field {name}");
        Assert.Equal(expected, value.ValueKind);
        return value;
    }

    private static async Task Until(Func<bool> condition)
    {
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(30));
        while (!condition())
            await Task.Delay(30, timeout.Token);
    }
}
