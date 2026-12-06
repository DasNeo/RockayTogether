using System.Net.Sockets;
using System.Text;

namespace RockayCompanion.Core.Net;

/// <summary>Connects to the host, sends the session code and raises every career it receives.</summary>
public sealed class GuestLink : IGuestChannel
{
    private readonly CancellationTokenSource _cts = new();
    private readonly string? _host;
    private readonly int _port;
    private TcpClient? _client;
    private Task? _readLoop;

    public event Action<string>? Log;
    public event Action<byte[]>? CareerReceived;
    public event Action? Disconnected;

    public GuestLink()
    {
    }

    /// <summary>For <see cref="IGuestChannel"/>: the host to connect to.</summary>
    public GuestLink(string host, int port)
    {
        _host = host;
        _port = port;
    }

    Task IGuestChannel.ConnectAsync(string sessionCode) =>
        ConnectAsync(_host ?? throw new InvalidOperationException("No host address set."), _port, sessionCode);

    /// <summary>Throws when the host cannot be reached or rejects the session code.</summary>
    public async Task ConnectAsync(string host, int port, string sessionCode)
    {
        _client = new TcpClient { NoDelay = true };
        using var timeout = CancellationTokenSource.CreateLinkedTokenSource(_cts.Token);
        timeout.CancelAfter(TimeSpan.FromSeconds(10));
        await _client.ConnectAsync(host, port, timeout.Token);
        var stream = _client.GetStream();
        await FrameCodec.WriteAsync(stream, new Frame(FrameType.Hello, Encoding.UTF8.GetBytes(sessionCode)), timeout.Token);
        var answer = await FrameCodec.ReadAsync(stream, timeout.Token);
        switch (answer?.Type)
        {
            case FrameType.Welcome:
                Log?.Invoke($"Connected to {host}:{port}.");
                _readLoop = ReadLoopAsync(stream, _cts.Token);
                return;
            case FrameType.Reject:
                throw new InvalidOperationException("Host rejected the connection: " + Encoding.UTF8.GetString(answer.Payload));
            default:
                throw new InvalidOperationException("Host closed the connection without an answer.");
        }
    }

    private async Task ReadLoopAsync(NetworkStream stream, CancellationToken ct)
    {
        try
        {
            while (await FrameCodec.ReadAsync(stream, ct) is { } frame)
            {
                if (frame.Type == FrameType.Career)
                {
                    Log?.Invoke($"Received career ({frame.Payload.Length} bytes).");
                    CareerReceived?.Invoke(frame.Payload);
                }
            }
            Log?.Invoke("Host closed the connection.");
        }
        catch (Exception ex) when (ex is IOException or SocketException or OperationCanceledException
                                       or InvalidDataException or ObjectDisposedException)
        {
            if (!ct.IsCancellationRequested)
            {
                Log?.Invoke($"Connection lost: {ex.Message}");
            }
        }
        if (!ct.IsCancellationRequested)
        {
            Disconnected?.Invoke();
        }
    }

    public async ValueTask DisposeAsync()
    {
        _cts.Cancel();
        _client?.Dispose();
        if (_readLoop is not null)
        {
            await _readLoop;
        }
        _cts.Dispose();
    }
}
