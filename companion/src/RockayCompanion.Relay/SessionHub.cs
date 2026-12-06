using System.Collections.Concurrent;
using Microsoft.AspNetCore.SignalR;
using RockayCompanion.Core.Net;

namespace RockayCompanion.Relay;

/// <summary>
/// Pairs a host with up to three guests by session code and forwards careers from the host to its
/// guests. Nothing is stored or logged beyond the connection ids of open sessions.
/// </summary>
public sealed class SessionHub(SessionRegistry sessions, ILogger<SessionHub> logger) : Hub
{
    private const int MaxFailedJoins = 5;

    public string CreateSession()
    {
        var code = sessions.Create(Context.ConnectionId)
                   ?? throw new HubException("The relay is full or this connection already hosts a session.");
        logger.LogInformation("Session opened ({Count} open).", sessions.Count);
        return code;
    }

    public async Task JoinSession(string code)
    {
        var result = sessions.Join(RelayProtocol.NormalizeCode(code), Context.ConnectionId);
        switch (result.Outcome)
        {
            case JoinOutcome.Joined:
                await Clients.Client(result.HostId!).SendAsync(RelayProtocol.GuestJoined, Context.ConnectionId, result.GuestCount);
                return;
            case JoinOutcome.Full:
                throw new HubException($"Session full ({RelayProtocol.MaxGuests} guests).");
            case JoinOutcome.AlreadyInSession:
                throw new HubException("This connection is already in a session.");
            default:
                if (CountFailedJoin() >= MaxFailedJoins)
                {
                    Context.Abort(); // stops trying codes one connection at a time
                }
                throw new HubException("No session with that code.");
        }
    }

    public Task SendCareer(byte[] career)
    {
        var guests = HostedGuests(career);
        return Clients.Clients(guests).SendAsync(RelayProtocol.Career, career);
    }

    public Task SendCareerTo(string guestId, byte[] career)
    {
        var guests = HostedGuests(career);
        if (!guests.Contains(guestId))
        {
            throw new HubException("That guest is not in your session.");
        }
        return Clients.Client(guestId).SendAsync(RelayProtocol.Career, career);
    }

    public override async Task OnDisconnectedAsync(Exception? exception)
    {
        var left = sessions.Leave(Context.ConnectionId);
        if (left.WasHost)
        {
            await Clients.Clients(left.Guests).SendAsync(RelayProtocol.SessionEnded, "The host left.");
            logger.LogInformation("Session closed ({Count} open).", sessions.Count);
        }
        else if (left.HostId is not null)
        {
            await Clients.Client(left.HostId).SendAsync(RelayProtocol.GuestCountChanged, left.Guests.Count);
        }
        await base.OnDisconnectedAsync(exception);
    }

    private IReadOnlyList<string> HostedGuests(byte[] career)
    {
        if (career.Length == 0 || career.Length > RelayProtocol.MaxCareerBytes)
        {
            throw new HubException("Career size out of range.");
        }
        return sessions.GuestsOfHost(Context.ConnectionId)
               ?? throw new HubException("Only the host of a session can send a career.");
    }

    private int CountFailedJoin()
    {
        var failed = Context.Items.TryGetValue("failedJoins", out var value) ? (int)value! + 1 : 1;
        Context.Items["failedJoins"] = failed;
        return failed;
    }
}
