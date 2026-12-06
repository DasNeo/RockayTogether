namespace RockayCompanion.Core.Net;

/// <summary>The host's side of a session: direct TCP (<see cref="HostLink"/>) or the relay.</summary>
public interface IHostChannel : IAsyncDisposable
{
    event Action<string>? Log;

    /// <summary>Raised with the number of connected guests.</summary>
    event Action<int>? GuestCountChanged;

    /// <summary>The code guests enter. Known after <see cref="StartAsync"/> (the relay assigns it).</summary>
    string SessionCode { get; }

    Task StartAsync();

    /// <summary>Sends to every guest now, and to every guest that joins later.</summary>
    Task SendCareerAsync(byte[] career);
}

/// <summary>A guest's side of a session: direct TCP (<see cref="GuestLink"/>) or the relay.</summary>
public interface IGuestChannel : IAsyncDisposable
{
    event Action<string>? Log;
    event Action<byte[]>? CareerReceived;

    /// <summary>The session ended without the guest asking (host left, connection lost).</summary>
    event Action? Disconnected;

    /// <summary>Throws when the host or relay can't be reached or the code is refused.</summary>
    Task ConnectAsync(string sessionCode);
}
