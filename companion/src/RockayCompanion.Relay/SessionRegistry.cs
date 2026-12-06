using RockayCompanion.Core.Net;

namespace RockayCompanion.Relay;

public enum JoinOutcome
{
    Joined,
    NoSuchSession,
    Full,
    AlreadyInSession,
}

public sealed record JoinResult(JoinOutcome Outcome, string? HostId = null, int GuestCount = 0);

public sealed record LeaveResult(bool WasHost, string? HostId, IReadOnlyList<string> Guests);

/// <summary>Open sessions in memory. One lock: the relay handles a handful of sessions at a time.</summary>
public sealed class SessionRegistry(int maxSessions = SessionRegistry.DefaultMaxSessions)
{
    public const int DefaultMaxSessions = 200;

    private readonly object _gate = new();
    private readonly Dictionary<string, Session> _byCode = [];
    private readonly Dictionary<string, Session> _byConnection = [];

    public int Count
    {
        get
        {
            lock (_gate)
            {
                return _byCode.Count;
            }
        }
    }

    /// <summary>Returns the new code, or null when the relay is full or the connection is in a session.</summary>
    public string? Create(string hostId)
    {
        lock (_gate)
        {
            if (_byCode.Count >= maxSessions || _byConnection.ContainsKey(hostId))
            {
                return null;
            }
            string code;
            do
            {
                code = RelayProtocol.NewSessionCode();
            }
            while (_byCode.ContainsKey(code));
            var session = new Session(code, hostId);
            _byCode[code] = session;
            _byConnection[hostId] = session;
            return code;
        }
    }

    public JoinResult Join(string code, string guestId)
    {
        lock (_gate)
        {
            if (_byConnection.ContainsKey(guestId))
            {
                return new JoinResult(JoinOutcome.AlreadyInSession);
            }
            if (!_byCode.TryGetValue(code, out var session))
            {
                return new JoinResult(JoinOutcome.NoSuchSession);
            }
            if (session.Guests.Count >= RelayProtocol.MaxGuests)
            {
                return new JoinResult(JoinOutcome.Full);
            }
            session.Guests.Add(guestId);
            _byConnection[guestId] = session;
            return new JoinResult(JoinOutcome.Joined, session.HostId, session.Guests.Count);
        }
    }

    /// <summary>The guests of the session this connection hosts, or null if it hosts none.</summary>
    public IReadOnlyList<string>? GuestsOfHost(string hostId)
    {
        lock (_gate)
        {
            return _byConnection.TryGetValue(hostId, out var s) && s.HostId == hostId ? [.. s.Guests] : null;
        }
    }

    /// <summary>Removes the connection. A leaving host closes its session and releases all guests.</summary>
    public LeaveResult Leave(string connectionId)
    {
        lock (_gate)
        {
            if (!_byConnection.Remove(connectionId, out var session))
            {
                return new LeaveResult(false, null, []);
            }
            if (session.HostId == connectionId)
            {
                _byCode.Remove(session.Code);
                foreach (var guest in session.Guests)
                {
                    _byConnection.Remove(guest);
                }
                return new LeaveResult(true, null, [.. session.Guests]);
            }
            session.Guests.Remove(connectionId);
            return new LeaveResult(false, session.HostId, [.. session.Guests]);
        }
    }

    private sealed class Session(string code, string hostId)
    {
        public string Code { get; } = code;
        public string HostId { get; } = hostId;
        public List<string> Guests { get; } = [];
    }
}
