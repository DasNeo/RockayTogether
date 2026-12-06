using System.Collections.ObjectModel;
using System.IO;
using System.Security.Cryptography;
using System.Windows.Threading;
using CommunityToolkit.Mvvm.ComponentModel;
using CommunityToolkit.Mvvm.Input;
using RockayCompanion.Core;
using RockayCompanion.Core.Game;
using RockayCompanion.Core.Net;

namespace RockayCompanion.ViewModels;

public sealed partial class MainViewModel : ObservableObject, IAsyncDisposable
{
    private const int MaxLogLines = 500;

    private readonly Dispatcher _dispatcher;
    private readonly DispatcherTimer _poll;
    private IHostChannel? _host;
    private CareerWatcher? _watcher;
    private IGuestChannel? _guest;
    private GameBridge? _bridge;
    private SwapJournal? _journal;
    private string? _pendingSeq;
    private bool _restoreWhenGameCloses;

    public MainViewModel()
    {
        _dispatcher = Dispatcher.CurrentDispatcher;
        var s = CompanionSettings.Load();
        IsHost = s.IsHost;
        HostAddress = s.HostAddress;
        Port = s.Port;
        SessionCode = string.IsNullOrWhiteSpace(s.SessionCode) ? NewSessionCode() : s.SessionCode;
        HostSaveDir = s.HostSaveDir;
        GuestSaveDir = s.GuestSaveDir;
        ModDir = s.ModDir;
        UseRelay = s.UseRelay;
        RelayUrl = s.RelayUrl;

        _poll = new DispatcherTimer(TimeSpan.FromSeconds(2), DispatcherPriority.Background, (_, _) => Poll(), _dispatcher);
        _poll.Start();
        Poll();
        if (!IsSwapActive)
        {
            ClearGuestSession(); // left behind by a crash: the slot holds the guest's own career
        }
        if (IsSwapActive && !IsGameRunning)
        {
            AddLog("A swap from an earlier session is still active; restoring your own career.");
            RestoreCore();
        }
    }

    public ObservableCollection<string> Log { get; } = [];

    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(IsGuest), nameof(SaveDir))]
    public partial bool IsHost { get; set; }

    public bool IsGuest
    {
        get => !IsHost;
        set => IsHost = !value;
    }

    /// <summary>Online: through the relay, nothing to set up. Direct: TCP to the host (LAN, Tailscale, forwarded port).</summary>
    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(UseDirect))]
    [NotifyCanExecuteChangedFor(nameof(NewCodeCommand))]
    public partial bool UseRelay { get; set; }

    public bool UseDirect
    {
        get => !UseRelay;
        set => UseRelay = !value;
    }

    // What the window shows for the chosen mode (Host/Join) and connection (Online/Direct).
    public bool ShowPort => UseDirect;
    public bool ShowHostAddress => IsGuest && UseDirect;
    public bool ShowNewCode => IsHost && UseDirect;
    public bool IsCodeReadOnly => IsHost && UseRelay;
    public string CodeHint => IsHost && UseRelay ? "Session code (assigned when you start)" : "Session code";

    partial void OnIsHostChanged(bool value) => NotifyLayout();
    partial void OnUseRelayChanged(bool value) => NotifyLayout();

    private void NotifyLayout()
    {
        foreach (var name in new[] { nameof(ShowPort), nameof(ShowHostAddress), nameof(ShowNewCode), nameof(IsCodeReadOnly), nameof(CodeHint) })
        {
            OnPropertyChanged(name);
        }
    }

    [ObservableProperty] public partial string RelayUrl { get; set; } = "";
    [ObservableProperty] public partial string HostAddress { get; set; } = "";
    [ObservableProperty] public partial int Port { get; set; }
    [ObservableProperty] public partial string SessionCode { get; set; } = "";
    [ObservableProperty] public partial string HostSaveDir { get; set; } = "";
    [ObservableProperty] public partial string GuestSaveDir { get; set; } = "";

    /// <summary>The save folder of the selected mode; what the Folders field edits.</summary>
    public string SaveDir
    {
        get => IsHost ? HostSaveDir : GuestSaveDir;
        set
        {
            if (IsHost) HostSaveDir = value; else GuestSaveDir = value;
            OnPropertyChanged();
        }
    }
    [ObservableProperty] public partial string ModDir { get; set; } = "";
    [ObservableProperty] public partial string Status { get; set; } = "Idle";
    [ObservableProperty] public partial bool IsGameRunning { get; set; }
    [ObservableProperty] public partial bool IsPeerConnected { get; set; }
    [ObservableProperty] public partial string PeerText { get; set; } = "Connected";

    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(IsIdle))]
    [NotifyCanExecuteChangedFor(nameof(StartCommand), nameof(StopCommand), nameof(RestoreCommand), nameof(NewCodeCommand))]
    public partial bool IsRunning { get; set; }

    [ObservableProperty]
    [NotifyCanExecuteChangedFor(nameof(RestoreCommand))]
    public partial bool IsSwapActive { get; set; }

    public bool IsIdle => !IsRunning;

    partial void OnIsGameRunningChanged(bool value) => RestoreCommand.NotifyCanExecuteChanged();

    // Online, the relay assigns the code when hosting starts.
    [RelayCommand(CanExecute = nameof(CanMakeCode))]
    private void NewCode() => SessionCode = NewSessionCode();

    private bool CanMakeCode() => IsIdle && UseDirect;

    [RelayCommand(CanExecute = nameof(IsIdle))]
    private async Task StartAsync()
    {
        SaveSettings();
        IsRunning = true;
        try
        {
            if (IsHost)
            {
                await StartHostAsync();
            }
            else
            {
                await StartGuestAsync();
            }
        }
        catch (Exception ex)
        {
            AddLog("Start failed: " + ex.Message);
            await StopCoreAsync();
        }
    }

    [RelayCommand(CanExecute = nameof(IsRunning))]
    private Task StopAsync() => StopCoreAsync();

    [RelayCommand(CanExecute = nameof(CanRestore))]
    private void Restore() => RestoreCore();

    private bool CanRestore() => IsSwapActive && !IsGameRunning && !IsRunning;

    private async Task StartHostAsync()
    {
        var host = UseRelay ? new RelayHostChannel(RelayUri()) : (IHostChannel)new HostLink(Port, SessionCode);
        _host = host;
        host.Log += AddLog;
        host.GuestCountChanged += count => OnUi(() =>
        {
            IsPeerConnected = count > 0;
            PeerText = $"{count}/{HostLink.MaxGuests} guests";
        });
        Status = UseRelay ? "Opening a session on the relay..." : "Starting...";
        await host.StartAsync();
        _watcher = new CareerWatcher(HostSaveDir);
        _watcher.Log += AddLog;
        _watcher.CareerChanged += data => _ = host.SendCareerAsync(data);
        _watcher.Start();
        if (UseRelay)
        {
            SessionCode = RelayProtocol.FormatCode(host.SessionCode);
            Status = $"Hosting online. Code: {SessionCode}";
            return;
        }
        var port = ((HostLink)host).Port;
        Status = $"Hosting on port {port}, code {SessionCode}";
        var addresses = HostAddresses.Find();
        AddLog(addresses.Count == 0
            ? "No network address found; guests on this PC use 127.0.0.1."
            : "Guests connect to: " + string.Join(", ", addresses) + $", port {port}.");
        if (!addresses.Any(a => a.Kind != AddressKind.Lan))
        {
            AddLog($"A friend outside your network needs Tailscale (both PCs) or TCP port {port} forwarded on your router to this PC; or use Online.");
        }
    }

    private Uri RelayUri() =>
        Uri.TryCreate(RelayUrl, UriKind.Absolute, out var uri) && uri.Scheme is "https" or "http"
            ? uri
            : throw new InvalidOperationException($"Relay address is not a valid URL: {RelayUrl}");

    private async Task StartGuestAsync()
    {
        _journal = new SwapJournal(GuestSaveDir, GamePaths.StateDir);
        _bridge = new GameBridge(ModDir, GuestSaveDir, GamePaths.IsGameRunning);
        if (!Directory.Exists(ModDir))
        {
            throw new DirectoryNotFoundException($"RockayLiveSync mod folder not found: {ModDir}");
        }
        _journal.Begin();
        IsSwapActive = true;
        AddLog("Your own career is backed up.");
        _bridge.SetGuestSession(true);
        var guest = UseRelay ? new RelayGuestChannel(RelayUri()) : (IGuestChannel)new GuestLink(HostAddress, Port);
        _guest = guest;
        guest.Log += AddLog;
        guest.CareerReceived += data => OnUi(() => Deliver(data));
        guest.Disconnected += () => OnUi(() => { IsPeerConnected = false; Status = "Host disconnected"; });
        var target = UseRelay ? $"session {RelayProtocol.FormatCode(RelayProtocol.NormalizeCode(SessionCode))}" : $"{HostAddress}:{Port}";
        Status = $"Connecting to {target}...";
        await guest.ConnectAsync(SessionCode);
        PeerText = "Connected";
        IsPeerConnected = true;
        Status = $"Joined {target}";
    }

    private void Deliver(byte[] career)
    {
        try
        {
            var result = _bridge!.Deliver(career);
            if (result.Installed)
            {
                AddLog("Game closed: host career installed; Continue loads it.");
                _pendingSeq = null;
            }
            else
            {
                AddLog($"Mirror requested (seq {result.Seq}); it runs once the campaign map is open.");
                AddLog(result.Army is { } a
                    ? $"Soldiers from the host: {a.Army} (available {a.Available})."
                    : $"Soldier counts not read ({result.ArmyError}); the top bar keeps the old ones.");
                _pendingSeq = result.Seq;
            }
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
        {
            AddLog("Delivering the career failed: " + ex.Message);
        }
    }

    private async Task StopCoreAsync()
    {
        _watcher?.Dispose();
        _watcher = null;
        if (_host is not null)
        {
            await _host.DisposeAsync();
            _host = null;
        }
        if (_guest is not null)
        {
            await _guest.DisposeAsync();
            _guest = null;
        }
        IsPeerConnected = false;
        IsRunning = false;
        Status = "Idle";
        _pendingSeq = null;
        ClearGuestSession();
        if (IsSwapActive)
        {
            if (IsGameRunning)
            {
                _restoreWhenGameCloses = true;
                AddLog("Your own career is restored when the game closes.");
            }
            else
            {
                RestoreCore();
            }
        }
    }

    /// <summary>Stops the mod's guest return (issue #12): the session is over.</summary>
    private void ClearGuestSession()
    {
        try
        {
            if (Directory.Exists(ModDir))
            {
                new GameBridge(ModDir, GuestSaveDir, GamePaths.IsGameRunning).SetGuestSession(false);
            }
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
        {
            AddLog("Could not clear the guest session marker: " + ex.Message);
        }
    }

    private void RestoreCore()
    {
        if (GamePaths.IsGameRunning())
        {
            AddLog("Close the game before restoring: it writes the career when it leaves the campaign.");
            return;
        }
        try
        {
            new SwapJournal(GuestSaveDir, GamePaths.StateDir).Restore();
            _restoreWhenGameCloses = false;
            AddLog("Your own career is restored.");
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or InvalidDataException)
        {
            AddLog("Restore failed: " + ex.Message);
        }
        Poll();
    }

    private void Poll()
    {
        IsGameRunning = GamePaths.IsGameRunning();
        IsSwapActive = new SwapJournal(GuestSaveDir, GamePaths.StateDir).IsActive;
        if (_restoreWhenGameCloses && !IsGameRunning && !IsRunning)
        {
            RestoreCore();
        }
        if (_pendingSeq is not null && _bridge?.ReadAck() is { } ack && ack.Seq == _pendingSeq)
        {
            AddLog(ack.Ok ? "Mirror applied in game." : "Mirror ran in game with errors; see the RockayLiveSync log.");
            _pendingSeq = null;
        }
    }

    private void SaveSettings() => new CompanionSettings
    {
        IsHost = IsHost,
        HostAddress = HostAddress,
        Port = Port,
        SessionCode = SessionCode,
        HostSaveDir = HostSaveDir,
        GuestSaveDir = GuestSaveDir,
        ModDir = ModDir,
        UseRelay = UseRelay,
        RelayUrl = RelayUrl,
    }.Save();

    private void AddLog(string message) => OnUi(() =>
    {
        Log.Add($"{DateTime.Now:HH:mm:ss}  {message}");
        while (Log.Count > MaxLogLines)
        {
            Log.RemoveAt(0);
        }
    });

    private void OnUi(Action action)
    {
        if (_dispatcher.CheckAccess())
        {
            action();
        }
        else
        {
            _dispatcher.BeginInvoke(action);
        }
    }

    private static string NewSessionCode() => RandomNumberGenerator.GetString("ABCDEFGHJKLMNPQRSTUVWXYZ23456789", 6);

    public async ValueTask DisposeAsync()
    {
        _poll.Stop();
        await StopCoreAsync();
    }
}
