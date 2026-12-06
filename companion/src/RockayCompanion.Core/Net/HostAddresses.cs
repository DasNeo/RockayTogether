using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;

namespace RockayCompanion.Core.Net;

public enum AddressKind
{
    Lan,
    Tailscale,
    Public,
}

public sealed record HostAddress(IPAddress Address, AddressKind Kind)
{
    public override string ToString() => Kind switch
    {
        AddressKind.Lan => $"{Address} (LAN)",
        AddressKind.Tailscale => $"{Address} (Tailscale)",
        _ => $"{Address} (public)",
    };
}

/// <summary>The host's own IPv4 addresses a guest could connect to, for the host to pass on.</summary>
public static class HostAddresses
{
    public static IReadOnlyList<HostAddress> Find()
    {
        var found = new List<HostAddress>();
        foreach (var nic in NetworkInterface.GetAllNetworkInterfaces())
        {
            if (nic.OperationalStatus != OperationalStatus.Up || nic.NetworkInterfaceType == NetworkInterfaceType.Loopback)
            {
                continue;
            }
            foreach (var unicast in nic.GetIPProperties().UnicastAddresses)
            {
                if (unicast.Address.AddressFamily == AddressFamily.InterNetwork && Classify(unicast.Address) is { } kind)
                {
                    found.Add(new HostAddress(unicast.Address, kind));
                }
            }
        }
        // Tailscale first: it is the one a friend outside the house can reach without a router change.
        return [.. found.OrderBy(a => a.Kind == AddressKind.Tailscale ? 0 : a.Kind == AddressKind.Lan ? 1 : 2)];
    }

    /// <summary>Null for loopback and link-local (169.254/16) addresses, which no guest can use.</summary>
    public static AddressKind? Classify(IPAddress address)
    {
        var b = address.GetAddressBytes();
        if (b.Length != 4 || b[0] == 127 || (b[0] == 169 && b[1] == 254))
        {
            return null;
        }
        if (b[0] == 100 && b[1] is >= 64 and <= 127)
        {
            return AddressKind.Tailscale; // 100.64.0.0/10, the shared range Tailscale uses
        }
        if (b[0] == 10 || (b[0] == 172 && b[1] is >= 16 and <= 31) || (b[0] == 192 && b[1] == 168))
        {
            return AddressKind.Lan;
        }
        return AddressKind.Public;
    }
}
