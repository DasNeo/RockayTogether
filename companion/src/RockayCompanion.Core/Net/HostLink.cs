using System.Net;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Text;

namespace RockayCompanion.Core.Net;

/// <summary>
/// Listens for one guest at a time. A guest must send the session code first; the host then
/// sends the latest career right away and every new one after that.
/// </summary>
public sealed class HostLink : IAsyncDisposable
{
    private readonly int _port;
    private readonly string _sessionCode;
    private readonly CancellationTokenSource _cts = new();
    private readonly SemaphoreSlim _sendLock = new(1, 1);
    private TcpListener? _listener;
    private TcpClient? _guest;
    private byte[]? _latestCareer;
    private Task? _acceptLoop;

    public HostLink(int port, string sessionCode)
    {
        _port = port;
        _sessionCode = sessionCode;
    }

    public event Action<string>? Log;
    public event Action<bool>? GuestConnectionChanged;

    public int Port => ((IPEndPoint?)_listener?.LocalEndpoint)?.Port ?? _port;

    public void Start()
    {
        _listener = new TcpListener(IPAddress.Any, _port);
        _listener.Start();
        Log?.Invoke($"Listening on port {Port}.");
        _acceptLoop = AcceptLoopAsync(_cts.Token);
    }

    public async Task SendCareerAsync(byte[] career)
    {
        _latestCareer = career;
        var guest = _guest;
        if (guest is null)
        {
            Log?.Invoke($"Career changed ({career.Length} bytes), no guest connected yet.");
            return;
        }
        await SendToAsync(guest, career);
    }

    private async Task SendToAsync(TcpClient guest, byte[] career)
    {
        await _sendLock.WaitAsync();
        try
        {
            await FrameCodec.WriteAsync(guest.GetStream(), new Frame(FrameType.Career, career), _cts.Token);
            Log?.Invoke($"Sent career ({career.Length} bytes).");
        }
        catch (Exception ex) when (ex is IOException or SocketException or ObjectDisposedException)
        {
            Log?.Invoke($"Sending failed: {ex.Message}");
            DropGuest(guest);
        }
        finally
        {
            _sendLock.Release();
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
        var remote = client.Client.RemoteEndPoint?.ToString() ?? "?";
        try
        {
            client.NoDelay = true;
            var stream = client.GetStream();
            using var helloTimeout = CancellationTokenSource.CreateLinkedTokenSource(ct);
            helloTimeout.CancelAfter(TimeSpan.FromSeconds(10));
            var hello = await FrameCodec.ReadAsync(stream, helloTimeout.Token);
            if (hello?.Type != FrameType.Hello || !CodeMatches(hello.Payload))
            {
                Log?.Invoke($"Rejected {remote}: wrong session code.");
                await FrameCodec.WriteAsync(stream, new Frame(FrameType.Reject, Encoding.UTF8.GetBytes("wrong session code")), ct);
                client.Dispose();
                return;
            }
            if (Interlocked.CompareExchange(ref _guest, client, null) is not null)
            {
                Log?.Invoke($"Rejected {remote}: a guest is already connected.");
                await FrameCodec.WriteAsync(stream, new Frame(FrameType.Reject, Encoding.UTF8.GetBytes("a guest is already connected")), ct);
                client.Dispose();
                return;
            }
            await FrameCodec.WriteAsync(stream, new Frame(FrameType.Welcome, []), ct);
            Log?.Invoke($"Guest connected from {remote}.");
            GuestConnectionChanged?.Invoke(true);
            if (_latestCareer is { } career)
            {
                await SendToAsync(client, career);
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
                Log?.Invoke($"Connection from {remote} ended: {ex.Message}");
            }
        }
        DropGuest(client);
    }

    private bool CodeMatches(byte[] payload)
    {
        var expected = Encoding.UTF8.GetBytes(_sessionCode);
        return CryptographicOperations.FixedTimeEquals(payload, expected);
    }

    private void DropGuest(TcpClient client)
    {
        if (Interlocked.CompareExchange(ref _guest, null, client) == client)
        {
            Log?.Invoke("Guest disconnected.");
            GuestConnectionChanged?.Invoke(false);
        }
        client.Dispose();
    }

    public async ValueTask DisposeAsync()
    {
        _cts.Cancel();
        _listener?.Stop();
        if (_guest is { } guest)
        {
            DropGuest(guest);
        }
        if (_acceptLoop is not null)
        {
            await _acceptLoop;
        }
        _cts.Dispose();
    }
}
