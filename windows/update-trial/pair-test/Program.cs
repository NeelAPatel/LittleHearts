using LittleHearts;
using LittleHearts.Core;
using System.Security.Cryptography;
using System.Text;

if (args.Length < 2 || args[0] is not ("pair" or "send" or "show") || (args[0] == "pair" ? args.Length != 3 : args.Length != 2))
    throw new ArgumentException("Use pair <appStateDir> <partnerStateDir>, send <partnerStateDir>, or show <stateDir>.");
string StatePath(string path)
{
    var full = Path.GetFullPath(path);
    if (full.Split(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar).Any(part => part.Equals("LittleHearts", StringComparison.OrdinalIgnoreCase)))
        throw new ArgumentException("Public data paths are forbidden.");
    return Path.Combine(full, "state.dat");
}
var paths = args.Skip(1).Select(StatePath).ToArray();
var relay = new Uri(WindowsBuildIdentity.Developer.RelayUrl);
async Task Until(Func<bool> ready)
{
    using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(60));
    while (!ready())
        await Task.Delay(100, timeout.Token);
}
if (args[0] == "show")
{
    var data = await DpapiStorage.Create(paths[0]).LoadAsync();
    var paired = data?.Confirmed == true && !data.PairingUnfinished && data.Token != null;
    string Hash(string? key) => key == null ? "none" : Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(key)))[..12];
    Console.WriteLine($"Paired: {(paired ? "yes" : "no")}\nOwn name: {data?.OwnName}\nPartner name: {data?.PartnerName}\nKey hashes: {Hash(data?.PublicKey)} {Hash(data?.PartnerKey)}");
    return;
}
await using var a = new CoupleClient(relay, DpapiStorage.Create(paths[0]));
await a.StartAsync();
await Until(() => a.Online);
if (args[0] == "send")
{
    await Until(() => a.State == ClientState.Paired);
    await a.SendMessageAsync("Update test message");
    Console.WriteLine("Message sent.");
    return;
}
if (string.Equals(paths[0], paths[1], StringComparison.OrdinalIgnoreCase)) throw new ArgumentException("State directories must differ.");
await using var b = new CoupleClient(relay, DpapiStorage.Create(paths[1]));
await b.StartAsync();
await Until(() => b.Online);
if (a.State != ClientState.Unpaired || b.State != ClientState.Unpaired) throw new InvalidOperationException("Both states must be unpaired.");
await a.CreateAsync();
await Until(() => a.Code != null);
await b.JoinAsync(a.Code!);
await Until(() => a.State == ClientState.Comparing && b.State == ClientState.Comparing);
await a.ConfirmAsync();
await b.ConfirmAsync();
await Until(() => a.State == ClientState.Paired && b.State == ClientState.Paired);
await a.SkipAboutYouAsync("Update Test A");
await b.SkipAboutYouAsync("Update Test B");
await Until(() => a.PartnerName == "Update Test B" && b.PartnerName == "Update Test A");
Console.WriteLine("Paired Update Test A and Update Test B.");
