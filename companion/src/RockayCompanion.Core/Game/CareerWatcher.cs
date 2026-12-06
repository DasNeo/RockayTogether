using System.Security.Cryptography;

namespace RockayCompanion.Core.Game;

/// <summary>
/// Host side. Raises the career bytes whenever the game finishes writing a new version. The game
/// writes on campaign load, after each job result and on leaving the campaign.
/// </summary>
public sealed class CareerWatcher : IDisposable
{
    private static readonly TimeSpan Debounce = TimeSpan.FromSeconds(1);

    private readonly string _path;
    private readonly FileSystemWatcher _watcher;
    private readonly Timer _timer;
    private byte[]? _lastHash;
    private int _busy;

    public CareerWatcher(string saveDir)
    {
        _path = Path.Combine(saveDir, GamePaths.CareerFile);
        _timer = new Timer(_ => _ = CheckAsync(), null, Timeout.Infinite, Timeout.Infinite);
        _watcher = new FileSystemWatcher(saveDir, GamePaths.CareerFile)
        {
            NotifyFilter = NotifyFilters.LastWrite | NotifyFilters.Size | NotifyFilters.FileName,
        };
        _watcher.Changed += (_, _) => Schedule();
        _watcher.Created += (_, _) => Schedule();
        _watcher.Renamed += (_, _) => Schedule();
    }

    public event Action<byte[]>? CareerChanged;
    public event Action<string>? Log;

    public void Start()
    {
        _watcher.EnableRaisingEvents = true;
        Schedule();
    }

    private void Schedule() => _timer.Change(Debounce, Timeout.InfiniteTimeSpan);

    private async Task CheckAsync()
    {
        if (Interlocked.Exchange(ref _busy, 1) == 1)
        {
            Schedule();
            return;
        }
        try
        {
            if (!File.Exists(_path))
            {
                Log?.Invoke($"No career at {_path}.");
                return;
            }
            var data = await GamePaths.ReadSharedAsync(_path);
            var hash = SHA256.HashData(data);
            if (_lastHash is not null && hash.AsSpan().SequenceEqual(_lastHash))
            {
                return;
            }
            _lastHash = hash;
            CareerChanged?.Invoke(data);
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
        {
            Log?.Invoke($"Reading the career failed: {ex.Message}");
        }
        finally
        {
            Interlocked.Exchange(ref _busy, 0);
        }
    }

    public void Dispose()
    {
        _watcher.Dispose();
        _timer.Dispose();
    }
}
