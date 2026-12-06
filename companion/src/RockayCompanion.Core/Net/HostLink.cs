using System.Net;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Text;

namespace RockayCompanion.Core.Net;

/// <summary>
/// Listens for up to <see cref="MaxGuests"/> guests (a heist holds four players). A guest must send
/// the session code first; the host then sends it the latest career right away and every new one
/// after that. One guest failing does not affect the others.
/// </summary>
public sealed class HostLink : IHostChannel
{
    public const int MaxGuests = 3;

    private readonly int _port;
    private readonly string _sessionCode;
    private readonly CancellationTokenSource _cts = new();
    private readonly object _gate = new();
    private readonly List<Guest> _guests = [];
    private TcpListener? _listener;
    private byte[]? _latestCareer;
    private Task? _acceptLoop;

    public HostLink(int port, string sessionCode)
    {
        _port = port;
        _sessionCode = sessionCode;
    }

    public event Action<string>? Log;

    /// <summary>Raised with the new number of connected guests.</summary>
    public event Action<int>? GuestCountChanged;

    public int Port => ((IPEndPoint?)_listener?.LocalEndpoint)?.Port ?? _port;

    public int GuestCount
    {
        get
        {
            lock (_gate)
            {
                return _guests.Count;
            }
        }
    }

    public string SessionCode => _sessionCode;

    public Task StartAsync()
    {
        Start();
        return Task.CompletedTask;
    }

    public void Start()
    {
        _listener = new TcpListener(IPAddress.Any, _port);
        _listener.Start();
        Log?.Invoke($"Listening on port {Port} for up to {MaxGuests} guests.");
        _acceptLoop = AcceptLoopAsync(_cts.Token);
    }

    public async Task SendCareerAsync(byte[] career)
    {
        Guest[] guests;
        lock (_gate)
        {
            _latestCareer = career;
            guests = [.. _guests];
        }
        if (guests.Length == 0)
        {
            Log?.Invoke($"Career changed ({career.Length} bytes), no guest connected yet.");
            return;
        }
        await Task.WhenAll(guests.Select(g => SendToAsync(g, career)));
    }

    private async Task SendToAsync(Guest guest, byte[] career)
    {
        await guest.SendLock.WaitAsync();
        try
        {
            await FrameCodec.WriteAsync(guest.Client.GetStream(), new Frame(FrameType.Career, career), _cts.Token);
            Log?.Invoke($"Sent career ({career.Length} bytes) to {guest.Name}.");
        }
        catch (Exception ex) when (ex is IOException or SocketException or ObjectDisposedException
                                       or OperationCanceledException or InvalidOperationException)
        {
            if (!_cts.IsCancellationRequested)
            {
                Log?.Invoke($"Sending to {guest.Name} failed: {ex.Message}");
            }
            DropGuest(guest);
        }
        finally
        {
            guest.SendLock.Release();
        }
    }

    private async Task AcceptLoopAsync(CancellationToken ct)
    {
        while (!ct.IsCancellationRequested)
        {
            TcpClient client;
            try
            {
                client = await _listener!.AcceptTcpClientAsync(ct);
            }
            catch (Exception ex) when (ex is OperationCanceledException or ObjectDisposedException or SocketException)
            {
                return;
            }
            _ = HandleGuestAsync(client, ct);
        }
    }

    private async Task HandleGuestAsync(TcpClient client, CancellationToken ct)
    {
        var guest = new Guest(client, client.Client.RemoteEndPoint?.ToString() ?? "?");
        var admitted = false;
        try
        {
            client.NoDelay = true;
            var stream = client.GetStream();
            using var helloTimeout = CancellationTokenSource.CreateLinkedTokenSource(ct);
            helloTimeout.CancelAfter(TimeSpan.FromSeconds(10));
            var hello = await FrameCodec.ReadAsync(stream, helloTimeout.Token);
            if (hello?.Type != FrameType.Hello || !CodeMatches(hello.Payload))
            {
                await RejectAsync(guest, "wrong session code", ct);
                return;
            }

            // Held from before the guest joins the list until Welcome is out, so a career sent by
            // SendCareerAsync meanwhile cannot overtake the Welcome frame.
            await guest.SendLock.WaitAsync(ct);
            byte[]? career;
            int count;
            lock (_gate)
            {
                if (_guests.Count >= MaxGuests)
                {
                    career = null;
                    count = -1;
                }
                else
                {
                    _guests.Add(guest);
                    admitted = true;
                    career = _latestCareer;
                    count = _guests.Count;
                }
            }
            if (!admitted)
            {
                guest.SendLock.Release();
                await RejectAsync(guest, $"session full ({MaxGuests} guests)", ct);
                return;
            }
            try
            {
                await FrameCodec.WriteAsync(stream, new Frame(FrameType.Welcome, []), ct);
            }
            finally
            {
                guest.SendLock.Release();
            }
            Log?.Invoke($"Guest {guest.Name} connected ({count}/{MaxGuests}).");
            GuestCountChanged?.Invoke(count);
            if (career is not null)
            {
                await SendToAsync(guest, career);
            }
            // The guest sends nothing after Hello; a read returning null means it left.
            while (await FrameCodec.ReadAsync(stream, ct) is not null)
            {
            }
        }
        catch (Exception ex) when (ex is IOException or SocketException or OperationCanceledException
                                       or InvalidDataException or ObjectDisposedException)
        {
            if (!ct.IsCancellationRequested)
            {
                Log?.Invoke($"Connection from {guest.Name} ended: {ex.Message}");
            }
        }
        if (admitted)
        {
            DropGuest(guest);
        }
        else
        {
            client.Dispose();
        }
    }

    private async Task RejectAsync(Guest guest, string reason, CancellationToken ct)
    {
        Log?.Invoke($"Rejected {guest.Name}: {reason}.");
        await FrameCodec.WriteAsync(guest.Client.GetStream(), new Frame(FrameType.Reject, Encoding.UTF8.GetBytes(reason)), ct);
    }

    private bool CodeMatches(byte[] payload)
    {
        var expected = Encoding.UTF8.GetBytes(_sessionCode);
        return CryptographicOperations.FixedTimeEquals(payload, expected);
    }

    private void DropGuest(Guest guest)
    {
        bool removed;
        int count;
        lock (_gate)
        {
            removed = _guests.Remove(guest);
            count = _guests.Count;
        }
        guest.Client.Dispose();
        if (removed)
        {
            Log?.Invoke($"Guest {guest.Name} disconnected ({count}/{MaxGuests}).");
            GuestCountChanged?.Invoke(count);
        }
    }

    public async ValueTask DisposeAsync()
    {
        _cts.Cancel();
        _listener?.Stop();
        Guest[] guests;
        lock (_gate)
        {
            guests = [.. _guests];
        }
        foreach (var guest in guests)
        {
            DropGuest(guest);
        }
        if (_acceptLoop is not null)
        {
            await _acceptLoop;
        }
        _cts.Dispose();
    }

    private sealed class Guest(TcpClient client, string name)
    {
        public TcpClient Client { get; } = client;
        public string Name { get; } = name;
        public SemaphoreSlim SendLock { get; } = new(1, 1);
    }
}
