using System.Reflection;
using LittleHearts.Core;
using Xunit;

public sealed class PairExpiryTests
{
    private sealed class MemoryStorage(ClientData? initial = null) : IClientStorage
    {
        public ClientData? Data { get; private set; } = initial;
        public Task<ClientData?> LoadAsync(CancellationToken cancellationToken = default) => Task.FromResult(Data);
        public Task SaveAsync(ClientData data, CancellationToken cancellationToken = default)
        {
            Data = data;
            return Task.CompletedTask;
        }
    }

    private static Task Receive(CoupleClient client, string frame) =>
        (Task)typeof(CoupleClient).GetMethod("OnFrame", BindingFlags.Instance | BindingFlags.NonPublic)!.Invoke(client, [frame])!;

    private static Task Disconnect(CoupleClient client, int? code) =>
        (Task)typeof(CoupleClient).GetMethod("OnDisconnected", BindingFlags.Instance | BindingFlags.NonPublic)!.Invoke(client, [code])!;

    [Theory]
    [InlineData(ClientState.Creating, false)]
    [InlineData(ClientState.Joining, false)]
    [InlineData(ClientState.Comparing, false)]
    public async Task DisconnectDuringUnconfirmedPairingShowsRetryMessageAndKeepsItAfterReady(ClientState state, bool confirmed)
    {
        await using var client = new CoupleClient(new Uri("ws://localhost:1"), new MemoryStorage());
        typeof(CoupleClient).GetProperty(nameof(CoupleClient.State))!.SetValue(client, state);
        typeof(CoupleClient).GetField("data", BindingFlags.Instance | BindingFlags.NonPublic)!.SetValue(client,
            new ClientData { Token = "token", PrivateKey = "private", Confirmed = confirmed });

        await Disconnect(client, null);

        Assert.Equal(ClientState.Unpaired, client.State);
        Assert.Equal("pairing_dropped", client.Error);
        await Receive(client, "{\"type\":\"ready\"}");
        Assert.Equal("pairing_dropped", client.Error);
    }

    [Fact]
    public async Task ConfirmedAttemptKeepsTokenUntilRelaySaysUnlinked()
    {
        var data = new ClientData
        {
            Token = "token",
            PrivateKey = "private",
            PublicKey = "public",
            PartnerKey = "partner",
            Confirmed = true,
            PairingUnfinished = true
        };
        var storage = new MemoryStorage(data);
        await using var client = new CoupleClient(new Uri("ws://localhost:1"), storage);
        typeof(CoupleClient).GetProperty(nameof(CoupleClient.State))!.SetValue(client, ClientState.Comparing);
        typeof(CoupleClient).GetField("data", BindingFlags.Instance | BindingFlags.NonPublic)!.SetValue(client, data);

        await Disconnect(client, null);

        Assert.Equal(ClientState.Comparing, client.State);
        Assert.Equal("token", storage.Data?.Token);
        Assert.Equal("private", storage.Data?.PrivateKey);
        Assert.Null(client.Error);

        await Receive(client, "{\"type\":\"unlinked\"}");

        Assert.Equal(ClientState.Unpaired, client.State);
        Assert.Equal("pairing_dropped", client.Error);
        Assert.Null(storage.Data?.Token);
        await Receive(client, "{\"type\":\"ready\"}");
        Assert.Equal("pairing_dropped", client.Error);
    }

    [Fact]
    public async Task ReadyAfterConfirmedAttemptCompletesPairingAndClearsUnfinishedMarker()
    {
        var data = new ClientData { Token = "token", Confirmed = true, PairingUnfinished = true };
        var storage = new MemoryStorage(data);
        await using var client = new CoupleClient(new Uri("ws://localhost:1"), storage);
        typeof(CoupleClient).GetProperty(nameof(CoupleClient.State))!.SetValue(client, ClientState.Comparing);
        typeof(CoupleClient).GetField("data", BindingFlags.Instance | BindingFlags.NonPublic)!.SetValue(client, data);

        await Disconnect(client, null);
        await Receive(client, "{\"type\":\"ready\"}");

        Assert.Equal(ClientState.Paired, client.State);
        Assert.False(storage.Data?.PairingUnfinished);
    }

    [Fact]
    public async Task CancelledFailureShowsRetryMessageAndReplacementKeepsItsMessage()
    {
        await using var client = new CoupleClient(new Uri("ws://localhost:1"), new MemoryStorage());
        typeof(CoupleClient).GetProperty(nameof(CoupleClient.State))!.SetValue(client, ClientState.Joining);
        await Receive(client, "{\"type\":\"pair.failed\",\"reason\":\"cancelled\"}");
        Assert.Equal("pairing_dropped", client.Error);

        typeof(CoupleClient).GetProperty(nameof(CoupleClient.State))!.SetValue(client, ClientState.Joining);
        await Disconnect(client, 4000);
        Assert.Equal("replaced", client.Error);
    }

    [Fact]
    public async Task ExpiredPreviousCodeDoesNotInterruptRenewal()
    {
        await using var client = new CoupleClient(new Uri("ws://localhost:1"), new MemoryStorage());
        typeof(CoupleClient).GetProperty(nameof(CoupleClient.State))!.SetValue(client, ClientState.Creating);

        await Receive(client, "{\"type\":\"pair.failed\",\"reason\":\"expired\"}");
        await Receive(client, $"{{\"type\":\"pair.code\",\"code\":\"ABC234\",\"expiresAt\":{DateTimeOffset.UtcNow.AddMinutes(10).ToUnixTimeMilliseconds()}}}");

        Assert.Equal(ClientState.Creating, client.State);
        Assert.Equal("ABC234", client.Code);
        Assert.Null(client.Error);
    }

    [Fact]
    public async Task ExpiredDisplayedCodeResetsClient()
    {
        await using var client = new CoupleClient(new Uri("ws://localhost:1"), new MemoryStorage());
        typeof(CoupleClient).GetProperty(nameof(CoupleClient.State))!.SetValue(client, ClientState.Creating);
        await Receive(client, $"{{\"type\":\"pair.code\",\"code\":\"ABC234\",\"expiresAt\":{DateTimeOffset.UtcNow.AddMinutes(10).ToUnixTimeMilliseconds()}}}");

        await Receive(client, "{\"type\":\"pair.failed\",\"reason\":\"expired\"}");

        Assert.Equal(ClientState.Unpaired, client.State);
        Assert.Null(client.Code);
        Assert.Equal("expired", client.Error);
    }

    [RelayFact]
    public async Task ExpiredCreatorCodeRequestsReplacement()
    {
        await using var client = new CoupleClient(new Uri(Environment.GetEnvironmentVariable("LITTLEHEARTS_TEST_RELAY")!), new MemoryStorage());
        await client.StartAsync();
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(20));
        while (!client.Online)
            await Task.Delay(30, timeout.Token);
        await client.CreateAsync();
        while (client.Code is null)
            await Task.Delay(30, timeout.Token);

        await Receive(client, "{\"type\":\"pair.failed\",\"reason\":\"expired\"}");
        while (client.Code is null)
            await Task.Delay(30, timeout.Token);
        Assert.Equal(ClientState.Creating, client.State);
        Assert.Null(client.Error);
    }

    [Fact]
    public async Task ExpiredJoinCodeShowsError()
    {
        await using var client = new CoupleClient(new Uri("ws://localhost:1"), new MemoryStorage());
        typeof(CoupleClient).GetProperty(nameof(CoupleClient.State))!.SetValue(client, ClientState.Joining);
        await Receive(client, "{\"type\":\"pair.failed\",\"reason\":\"expired\"}");
        Assert.Equal(ClientState.Unpaired, client.State);
        Assert.Equal("expired", client.Error);
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task ExpiredAfterJoinResetsCreatorAndJoiner(bool creator)
    {
        await using var client = new CoupleClient(new Uri("ws://localhost:1"), new MemoryStorage());
        typeof(CoupleClient).GetField("data", BindingFlags.Instance | BindingFlags.NonPublic)!.SetValue(client,
            new ClientData { Creator = creator, Token = "token", PrivateKey = "private", PartnerKey = "partner" });
        typeof(CoupleClient).GetProperty(nameof(CoupleClient.State))!.SetValue(client, ClientState.Comparing);

        await Receive(client, "{\"type\":\"pair.failed\",\"reason\":\"expired\"}");

        Assert.Equal(ClientState.Unpaired, client.State);
        Assert.Null(client.Code);
        Assert.Equal("expired", client.Error);
    }
}
