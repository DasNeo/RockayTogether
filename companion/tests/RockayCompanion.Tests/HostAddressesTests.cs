using System.Net;
using RockayCompanion.Core.Net;

namespace RockayCompanion.Tests;

public class HostAddressesTests
{
    [Theory]
    [InlineData("192.168.1.20", AddressKind.Lan)]
    [InlineData("10.0.0.5", AddressKind.Lan)]
    [InlineData("172.16.4.1", AddressKind.Lan)]
    [InlineData("172.31.255.1", AddressKind.Lan)]
    [InlineData("100.64.0.1", AddressKind.Tailscale)]
    [InlineData("100.127.10.20", AddressKind.Tailscale)]
    [InlineData("100.128.0.1", AddressKind.Public)]
    [InlineData("172.32.0.1", AddressKind.Public)]
    [InlineData("8.8.8.8", AddressKind.Public)]
    public void Addresses_are_labelled(string address, AddressKind kind)
    {
        Assert.Equal(kind, HostAddresses.Classify(IPAddress.Parse(address)));
    }

    [Theory]
    [InlineData("127.0.0.1")]
    [InlineData("169.254.3.4")]
    public void Unusable_addresses_are_skipped(string address)
    {
        Assert.Null(HostAddresses.Classify(IPAddress.Parse(address)));
    }

    [Fact]
    public void Finding_addresses_on_this_pc_does_not_throw()
    {
        Assert.All(HostAddresses.Find(), a => Assert.NotEqual(IPAddress.Loopback, a.Address));
    }
}
