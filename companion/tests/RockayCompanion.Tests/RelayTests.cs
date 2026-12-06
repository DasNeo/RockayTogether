using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Hosting.Server;
using Microsoft.AspNetCore.Hosting.Server.Features;
using Microsoft.AspNetCore.SignalR;
using Microsoft.AspNetCore.SignalR.Client;
using Microsoft.Extensions.DependencyInjection;
using RockayCompanion.Core.Net;
using RockayCompanion.Relay;

namespace RockayCompanion.Tests;

/// <summary>The real relay on a free local port, the real relay clients against it.</summary>
public sealed class RelayTests : IAsyncLifetime
{
    private static readonly TimeSpan Timeout = TimeSpan.FromSeconds(10);
    private readonly List<IAsyncDisposable> _disposables = [];
    private WebApplication _relay = null!;
    private Uri _url = null!;

    public async Task InitializeAsync()
    {
        _relay = RelayApp.Build(["--urls", "http://127.0.0.1:0", "--Logging:LogLevel:Default=Warning"], maxSessions: 3);
        await _relay.StartAsync();
        var address = _relay.Services.GetRequiredService<IServer>().Features.Get<IServerAddressesFeature>()!.Addresses.First();
        _url = new Uri(address);
    }

    public async Task DisposeAsync()
    {
        foreach (var d in Enumerable.Reverse(_disposables))
        {
            await d.DisposeAsync();
        }
        await _relay.StopAsync();
        await _relay.DisposeAsync();
    }

    private T Track<T>(T item) where T : IAsyncDisposable
    {
        _disposables.Add(item);
        return item;
    }

    private async Task<(RelayHostChannel Host, List<int> Counts)> HostAsync()
    {
        var host = Track(new RelayHostChannel(_url));
        var counts = new List<int>();
        host.GuestCountChanged += c => { lock (counts) counts.Add(c); };
        await host.StartAsync();
        return (host, counts);
    }

    private sealed class Received
    {
        private readonly List<byte[]> _items = [];
        private TaskCompletionSource _next = new(TaskCreationOptions.RunContinuationsAsynchronously);

        public void Add(byte[] item)
        {
            lock (_items)
            {
                _items.Add(item);
                _next.TrySetResult();
            }
        }

        public async Task<byte[]> NthAsync(int n)
        {
            while (true)
            {
                Task wait;
                lock (_items)
                {
                    if (_items.Count >= n)
                    {
                        return _items[n - 1];
                    }
                    _next = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
                    wait = _next.Task;
                }
                await wait.WaitAsync(Timeout);
            }
        }
    }

    private async Task<(RelayGuestChannel Guest, Received Received)> JoinAsync(string code)
    {
        var guest = Track(new RelayGuestChannel(_url));
        var received = new Received();
        guest.CareerReceived += received.Add;
        await guest.ConnectAsync(code);
        return (guest, received);
    }

    private static async Task Eventually(Func<bool> condition, string what)
    {
        var deadline = DateTime.UtcNow + Timeout;
        while (!condition())
        {
            Assert.True(DateTime.UtcNow < deadline, "Timed out waiting for " + what);
            await Task.Delay(20);
        }
    }

    [Fact]
    public async Task Host_gets_a_readable_code_from_the_relay()
    {
        var (host, _) = await HostAsync();

        Assert.Equal(RelayProtocol.CodeLength, host.SessionCode.Length);
        Assert.Equal(host.SessionCode, RelayProtocol.NormalizeCode(host.SessionCode));
    }

    [Fact]
    public async Task Three_guests_get_the_latest_career_on_join_and_every_change_after()
    {
        var (host, counts) = await HostAsync();
        await host.SendCareerAsync([1]); // before anyone joined
        var guests = new List<Received>();
        for (var i = 0; i < 3; i++)
        {
            guests.Add((await JoinAsync(host.SessionCode)).Received);
        }
        foreach (var g in guests)
        {
            Assert.Equal([1], await g.NthAsync(1));
        }
        await Eventually(() => { lock (counts) return counts.Contains(3); }, "three guests");

        await host.SendCareerAsync([2, 2]);

        foreach (var g in guests)
        {
            Assert.Equal([2, 2], await g.NthAsync(2));
        }
    }

    [Fact]
    public async Task A_code_is_accepted_the_way_people_type_it()
    {
        var (host, _) = await HostAsync();
        await host.SendCareerAsync([5]);
        var typed = RelayProtocol.FormatCode(host.SessionCode).ToLowerInvariant();

        var (_, received) = await JoinAsync(" " + typed + " ");

        Assert.Equal([5], await received.NthAsync(1));
    }

    [Fact]
    public async Task A_wrong_code_is_refused()
    {
        await HostAsync();
        var guest = Track(new RelayGuestChannel(_url));

        var ex = await Assert.ThrowsAsync<InvalidOperationException>(() => guest.ConnectAsync("AAAAAAAA"));
        Assert.Contains("No session with that code", ex.Message);
    }

    [Fact]
    public async Task A_fourth_guest_is_refused()
    {
        var (host, _) = await HostAsync();
        for (var i = 0; i < 3; i++)
        {
            await JoinAsync(host.SessionCode);
        }
        var fourth = Track(new RelayGuestChannel(_url));

        var ex = await Assert.ThrowsAsync<InvalidOperationException>(() => fourth.ConnectAsync(host.SessionCode));
        Assert.Contains("Session full", ex.Message);
    }

    [Fact]
    public async Task Guests_are_told_when_the_host_leaves()
    {
        var (host, _) = await HostAsync();
        var (guest, _) = await JoinAsync(host.SessionCode);
        var ended = new TaskCompletionSource();
        guest.Disconnected += () => ended.TrySetResult();

        await host.DisposeAsync();

        await ended.Task.WaitAsync(Timeout);
    }

    [Fact]
    public async Task The_host_sees_a_guest_leave()
    {
        var (host, counts) = await HostAsync();
        var (guest, _) = await JoinAsync(host.SessionCode);
        await Eventually(() => { lock (counts) return counts.LastOrDefault() == 1; }, "one guest");

        await guest.DisposeAsync();

        await Eventually(() => { lock (counts) return counts.LastOrDefault() == 0; }, "guest leaving");
    }

    [Fact]
    public async Task Only_the_host_can_send_careers()
    {
        var (host, _) = await HostAsync();
        await JoinAsync(host.SessionCode);
        var intruder = Track(new HubConnectionBuilder().WithUrl(new Uri(_url, RelayProtocol.HubPath)).Build());
        await intruder.StartAsync();

        await Assert.ThrowsAsync<HubException>(() => intruder.InvokeAsync(RelayProtocol.SendCareer, new byte[] { 6 }));
    }

    [Fact]
    public async Task Guessing_codes_gets_the_connection_closed()
    {
        await HostAsync();
        var guesser = Track(new HubConnectionBuilder().WithUrl(new Uri(_url, RelayProtocol.HubPath)).Build());
        var closed = new TaskCompletionSource();
        guesser.Closed += _ => { closed.TrySetResult(); return Task.CompletedTask; };
        await guesser.StartAsync();

        for (var i = 0; i < 5; i++)
        {
            try
            {
                await guesser.InvokeAsync(RelayProtocol.JoinSession, $"WRONG00{i}");
            }
            catch (Exception)
            {
                // the first four are refused, the fifth also closes the connection
            }
        }

        await closed.Task.WaitAsync(Timeout);
    }

    [Fact]
    public async Task The_relay_refuses_sessions_beyond_its_limit()
    {
        for (var i = 0; i < 3; i++)
        {
            await HostAsync();
        }
        var extra = Track(new RelayHostChannel(_url));

        var ex = await Assert.ThrowsAsync<InvalidOperationException>(extra.StartAsync);
        Assert.Contains("full", ex.Message);
    }

    [Fact]
    public async Task Behind_a_local_tunnel_the_connect_limit_counts_per_forwarded_client()
    {
        using var http = new HttpClient { BaseAddress = _url };
        async Task<System.Net.HttpStatusCode> NegotiateAs(string client)
        {
            using var request = new HttpRequestMessage(HttpMethod.Post, RelayProtocol.HubPath + "/negotiate?negotiateVersion=1");
            request.Headers.Add("X-Forwarded-For", client);
            using var response = await http.SendAsync(request);
            return response.StatusCode;
        }

        for (var i = 0; i < RelayApp.ConnectsPerMinute; i++)
        {
            Assert.Equal(System.Net.HttpStatusCode.OK, await NegotiateAs("203.0.113.7"));
        }

        Assert.Equal(System.Net.HttpStatusCode.TooManyRequests, await NegotiateAs("203.0.113.7"));
        Assert.Equal(System.Net.HttpStatusCode.OK, await NegotiateAs("198.51.100.20"));
    }
}
