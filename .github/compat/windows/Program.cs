using LittleHearts.Core;


// Copied into each release: keep this limited to APIs present since v1.0.2.
public class Program
{
    public static async Task Main()
    {
        var folder = Environment.GetEnvironmentVariable("LH_MIX_DIR")!;
        var side = Environment.GetEnvironmentVariable("LH_MIX_SIDE")!;
        var other = side == "a" ? "b" : "a";
        var phase = Environment.GetEnvironmentVariable("LH_MIX_PHASE")!;
        var creates = Environment.GetEnvironmentVariable("LH_MIX_CREATOR") == side;
        var unlink = Environment.GetEnvironmentVariable("LH_MIX_UNLINK") == side;
        var state = Path.Combine(folder, "state-" + side);
        Directory.CreateDirectory(state);
        await using var client = new CoupleClient(new Uri(Environment.GetEnvironmentVariable("LITTLEHEARTS_TEST_RELAY")!),
            new AtomicFileStorage(Path.Combine(state, "state.dat"), bytes => bytes, bytes => bytes));
        await client.StartAsync();
        await Until(() => client.Online, "relay");
        if (phase != "resume")
        {
            if (creates)
            {
                await client.CreateAsync();
                await Until(() => client.Code is not null, "code");
                Write(folder, "code", client.Code!);
            }
            else await client.JoinAsync(await Read(folder, "code"));
            await Until(() => client.State == ClientState.Comparing, "comparison");
            Write(folder, "emoji-" + side, string.Join(' ', client.Emoji));
            if (string.Join(' ', client.Emoji) != await Read(folder, "emoji-" + other)) throw new Exception("Emoji mismatch");
            await client.ConfirmAsync();
            await Until(() => client.State == ClientState.Paired, "pairing");
            await client.CompleteAboutYouAsync(side == "a" ? "Alice" : "Bob", side == "a" ? "🐱" : "🐰");
        }
        else if (client.State != ClientState.Paired) throw new Exception("Not paired after restart");

        await Until(() => client.PartnerName == (side == "a" ? "Bob" : "Alice") &&
            client.PartnerOwnAvatar == (side == "a" ? "🐰" : "🐱"), "partner profile");
        await client.SendMessageAsync(phase + " from " + side);
        await Until(() => client.Received?.Text == phase + " from " + other, "message");
        await Until(() => client.Outgoing is null, "delivery");
        Write(folder, phase + "-done-" + side, "done");
        await Read(folder, phase + "-done-" + other);
        if (phase != "prepare")
        {
            if (unlink) await client.UnlinkAsync();
            await Until(() => client.State == ClientState.Unpaired, "unlink");
        }
    }

    private static void Write(string folder, string name, string value)
    {
        var target = Path.Combine(folder, name);
        var temp = target + ".tmp";
        File.WriteAllText(temp, value);
        File.Move(temp, target);
    }

    private static async Task<string> Read(string folder, string name)
    {
        var path = Path.Combine(folder, name);
        await Until(() => File.Exists(path), name);
        return await File.ReadAllTextAsync(path);
    }

    private static async Task Until(Func<bool> condition, string what)
    {
        var deadline = DateTime.UtcNow.AddSeconds(60);
        while (!condition())
        {
            if (DateTime.UtcNow >= deadline) throw new TimeoutException("Timed out waiting for " + what);
            await Task.Delay(50);
        }
    }
}
