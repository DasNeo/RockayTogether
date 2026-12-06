using Microsoft.AspNetCore.SignalR;
using Microsoft.AspNetCore.SignalR.Client;

namespace RockayCompanion.Core.Net;

internal static class RelayConnection
{
    public static HubConnection Build(Uri relay) =>
        new HubConnectionBuilder().WithUrl(new Uri(relay, RelayProtocol.HubPath)).Build();

    /// <summary>The server's HubException text without SignalR's "An unexpected error..." prefix.</summary>
    public static string Reason(Exception ex)
    {
        var message = ex.Message;
        var marker = "HubException: ";
        var at = message.IndexOf(marker, StringComparison.Ordinal);
        return at >= 0 ? message[(at + marker.Length)..] : message;
    }
}

/// <summary>Hosts a session on the relay: no open port needed, the relay assigns the code.</summary>
public sealed class RelayHostChannel : IHostChannel
{
    private readonly HubConnection _connection;
    private readonly Uri _relay;
    private byte[]? _latestCareer;
    private int _guestCount;
    private bool _disposing;

    public RelayHostChannel(Uri relay)
    {
        _relay = relay;
        _connection = RelayConnection.Build(relay);
        _connection.On<string, int>(RelayProtocol.GuestJoined, OnGuestJoined);
        _connection.On<int>(RelayProtocol.GuestCountChanged, count =>
        {
            _guestCount = count;
            Log?.Invoke($"A guest left ({count}/{RelayProtocol.MaxGuests}).");
            GuestCountChanged?.Invoke(count);
        });
        _connection.Closed += ex =>
        {
            if (!_disposing)
            {
                Log?.Invoke("Lost the connection to the relay" + (ex is null ? "." : $": {ex.Message}"));
                _guestCount = 0;
                GuestCountChanged?.Invoke(0);
            }
            return Task.CompletedTask;
        };
    }

    public event Action<string>? Log;
    public event Action<int>? GuestCountChanged;

    public string SessionCode { get; private set; } = "";

    public async Task StartAsync()
    {
        await _connection.StartAsync();
        try
        {
            SessionCode = await _connection.InvokeAsync<string>(RelayProtocol.CreateSession);
        }
        catch (HubException ex)
        {
            throw new InvalidOperationException(RelayConnection.Reason(ex), ex);
        }
        Log?.Invoke($"Session open on {_relay.Host}. Guests join with code {RelayProtocol.FormatCode(SessionCode)}.");
    }

    public async Task SendCareerAsync(byte[] career)
    {
        _latestCareer = career;
        if (_guestCount == 0)
        {
            Log?.Invoke($"Career changed ({career.Length} bytes), no guest connected yet.");
            return;
        }
        try
        {
            await _connection.InvokeAsync(RelayProtocol.SendCareer, career);
            Log?.Invoke($"Sent career ({career.Length} bytes) to {_guestCount} guest(s).");
        }
        catch (Exception ex) when (ex is HubException or InvalidOperationException or IOException)
        {
            Log?.Invoke("Sending failed: " + RelayConnection.Reason(ex));
        }
    }

    private void OnGuestJoined(string guestId, int count)
    {
        _guestCount = count;
        Log?.Invoke($"Guest joined ({count}/{RelayProtocol.MaxGuests}).");
        GuestCountChanged?.Invoke(count);
        if (_latestCareer is { } career)
        {
            // Not awaited inside the handler: the client processes incoming messages one at a time,
            // and waiting for the invocation's answer here would wait on this very loop.
            _ = Task.Run(async () =>
            {
                try
                {
                    await _connection.InvokeAsync(RelayProtocol.SendCareerTo, guestId, career);
                    Log?.Invoke($"Sent career ({career.Length} bytes) to the new guest.");
                }
                catch (Exception ex) when (ex is HubException or InvalidOperationException or IOException)
                {
                    Log?.Invoke("Sending to the new guest failed: " + RelayConnection.Reason(ex));
                }
            });
        }
    }

    public async ValueTask DisposeAsync()
    {
        _disposing = true;
        await _connection.DisposeAsync();
    }
}

/// <summary>Joins a session on the relay with its code.</summary>
public sealed class RelayGuestChannel : IGuestChannel
{
    private readonly HubConnection _connection;
    private bool _disposing;
    private bool _ended;

    public RelayGuestChannel(Uri relay)
    {
        _connection = RelayConnection.Build(relay);
        _connection.On<byte[]>(RelayProtocol.Career, career =>
        {
            Log?.Invoke($"Received career ({career.Length} bytes).");
            CareerReceived?.Invoke(career);
        });
        _connection.On<string>(RelayProtocol.SessionEnded, reason =>
        {
            _ended = true;
            Log?.Invoke("Session ended: " + reason);
            Disconnected?.Invoke();
        });
        _connection.Closed += ex =>
        {
            if (!_disposing && !_ended)
            {
                Log?.Invoke("Lost the connection to the relay" + (ex is null ? "." : $": {ex.Message}"));
                Disconnected?.Invoke();
            }
            return Task.CompletedTask;
        };
    }

    public event Action<string>? Log;
    public event Action<byte[]>? CareerReceived;
    public event Action? Disconnected;

    public async Task ConnectAsync(string sessionCode)
    {
        await _connection.StartAsync();
        try
        {
            await _connection.InvokeAsync(RelayProtocol.JoinSession, RelayProtocol.NormalizeCode(sessionCode));
        }
        catch (HubException ex)
        {
            throw new InvalidOperationException(RelayConnection.Reason(ex), ex);
        }
        Log?.Invoke("Joined the session.");
    }

    public async ValueTask DisposeAsync()
    {
        _disposing = true;
        await _connection.DisposeAsync();
    }
}
