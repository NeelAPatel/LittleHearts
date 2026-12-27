using System.Security.Cryptography;
using System.Text.Json;
using LittleHearts.Core;
using Microsoft.UI.Dispatching;

namespace WidBarWidget1.ExtensionApp;

// Only the fields displayed by the widget are materialized from the encrypted file.
internal sealed class LittleHeartsState : IDisposable
{
    internal sealed class Data
    {
        public bool Confirmed
        {
            get; set;
        }
        public StoredMessage? Received
        {
            get; set;
        }
        public long? ReceivedAt
        {
            get; set;
        }
        public SentMessage? LastSent
        {
            get; set;
        }
        public string? PartnerName
        {
            get; set;
        }
        public string? PartnerAvatar
        {
            get; set;
        }
        public string? PartnerAvatarOverride
        {
            get; set;
        }
        public PartnerProfile? Profile
        {
            get; set;
        }
        public AvatarSettings? Settings
        {
            get; set;
        }
    }
    internal sealed class AvatarSettings
    {
        public string? Avatar
        {
            get; set;
        }
    }
    private readonly string path = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), WindowsBuildIdentity.Current.DataRoot, "default", "state.dat");
    private readonly DispatcherQueue dispatcher;
    private readonly System.Threading.Timer timer;
    private FileSystemWatcher? watcher;
    private bool disposed;
    private string? seen;
    public Data Current { get; private set; } = new();
    public event Action? Changed;
    public LittleHeartsState(DispatcherQueue dispatcher)
    {
        this.dispatcher = dispatcher;
        timer = new System.Threading.Timer(_ => Schedule(), null, TimeSpan.Zero, TimeSpan.FromSeconds(2));
    }
    private void Schedule() => dispatcher.TryEnqueue(Refresh);
    private void Refresh()
    {
        if (disposed)
            return;
        try
        {
            var directory = Path.GetDirectoryName(path)!;
            if (watcher == null && Directory.Exists(directory))
            {
                watcher = new FileSystemWatcher(directory, "state.dat") { NotifyFilter = NotifyFilters.FileName | NotifyFilters.LastWrite | NotifyFilters.Size };
                watcher.Changed += OnChange;
                watcher.Created += OnChange;
                watcher.Deleted += OnChange;
                watcher.Renamed += OnRename;
                watcher.EnableRaisingEvents = true;
            }
            Data next;
            try
            {
                byte[] encrypted;
                using (var file = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
                using (var buffer = new MemoryStream())
                {
                    file.CopyTo(buffer);
                    encrypted = buffer.ToArray();
                }
                var plain = ProtectedData.Unprotect(encrypted, null, DataProtectionScope.CurrentUser);
                try
                {
                    next = JsonSerializer.Deserialize<Data>(plain) ?? throw new JsonException();
                }
                finally { CryptographicOperations.ZeroMemory(plain); }
            }
            catch (FileNotFoundException) { next = new Data(); }
            catch (DirectoryNotFoundException) { next = new Data(); }
            // The poll must not redraw the panel when nothing changed.
            var key = JsonSerializer.Serialize(next) + Running();
            if (key == seen)
                return;
            seen = key;
            Current = next;
            Changed?.Invoke();
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or CryptographicException or JsonException) { }
    }
    private void OnChange(object sender, FileSystemEventArgs e) => Schedule();
    private void OnRename(object sender, RenamedEventArgs e) => Schedule();
    public static bool Running()
    {
        try
        {
            if (Mutex.TryOpenExisting(WindowsBuildIdentity.Current.MutexName("default"), out var mutex))
            {
                mutex.Dispose();
                return true;
            }
        }
        catch (UnauthorizedAccessException) { }
        return false;
    }
    public static bool Activate()
    {
        try
        {
            if (EventWaitHandle.TryOpenExisting(WindowsBuildIdentity.Current.ActivationEventName("default"), out var handle))
            {
                using (handle)
                    return handle.Set();
            }
        }
        catch (UnauthorizedAccessException) { }
        return false;
    }
    public void Dispose()
    {
        disposed = true;
        timer.Dispose();
        watcher?.Dispose();
    }
}
