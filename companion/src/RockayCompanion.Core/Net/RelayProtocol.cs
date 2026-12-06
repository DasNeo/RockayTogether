using System.Security.Cryptography;

namespace RockayCompanion.Core.Net;

/// <summary>
/// The contract between the companion and the relay (a SignalR hub). Everyone connects out to
/// the relay, so nobody needs an open port. The relay stores nothing and only forwards careers
/// within a session.
/// </summary>
public static class RelayProtocol
{
    public const string HubPath = "/session";

    // Client -> relay.
    public const string CreateSession = nameof(CreateSession); // host; returns the session code
    public const string JoinSession = nameof(JoinSession);     // guest; (code)
    public const string SendCareer = nameof(SendCareer);       // host; (bytes) to every guest
    public const string SendCareerTo = nameof(SendCareerTo);   // host; (guestId, bytes) to one guest

    // Relay -> client.
    public const string Career = nameof(Career);                       // guest; (bytes)
    public const string GuestJoined = nameof(GuestJoined);             // host; (guestId, count)
    public const string GuestCountChanged = nameof(GuestCountChanged); // host; (count)
    public const string SessionEnded = nameof(SessionEnded);           // guest; (reason)

    /// <summary>A career is about 15 KB; this leaves room and still bounds what one call may send.</summary>
    public const int MaxCareerBytes = 1024 * 1024;

    public const int MaxGuests = HostLink.MaxGuests;

    // No 0/O, 1/I/L: codes are read out and typed by people.
    private const string CodeAlphabet = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";
    public const int CodeLength = 8;

    /// <summary>8 characters from 31 is about 40 bits: not guessable against the relay's limits.</summary>
    public static string NewSessionCode() => RandomNumberGenerator.GetString(CodeAlphabet, CodeLength);

    /// <summary>Accepts what people type: any case, spaces and dashes ("k7mq-2pxa").</summary>
    public static string NormalizeCode(string code) =>
        new string(code.Where(char.IsLetterOrDigit).Select(char.ToUpperInvariant).ToArray());

    /// <summary>Display form, e.g. K7MQ-2PXA.</summary>
    public static string FormatCode(string code) =>
        code.Length == CodeLength ? code[..4] + "-" + code[4..] : code;
}
