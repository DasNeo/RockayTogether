using RockayCompanion.Core.Game;
using RockayCompanion.Core.Net;

namespace RockayCompanion.Tests;

public class LinkTests
{
    private static readonly TimeSpan Timeout = TimeSpan.FromSeconds(10);

    [Fact]
    public async Task Frames_round_trip()
    {
        using var stream = new MemoryStream();
        await FrameCodec.WriteAsync(stream, new Frame(FrameType.Career, [1, 2, 3]));
        await FrameCodec.WriteAsync(stream, new Frame(FrameType.Welcome, []));
        stream.Position = 0;

        var first = await FrameCodec.ReadAsync(stream);
        var second = await FrameCodec.ReadAsync(stream);
        var end = await FrameCodec.ReadAsync(stream);

        Assert.Equal(FrameType.Career, first!.Type);
        Assert.Equal([1, 2, 3], first.Payload);
        Assert.Equal(FrameType.Welcome, second!.Type);
        Assert.Null(end);
    }

    [Fact]
    public async Task An_oversized_frame_is_refused()
    {
        using var stream = new MemoryStream([4, 0xFF, 0xFF, 0xFF, 0x7F]);
        await Assert.ThrowsAsync<InvalidDataException>(() => FrameCodec.ReadAsync(stream));
    }

    [Fact]
    public async Task Guest_gets_the_latest_career_on_connect_and_every_change_after()
    {
        await using var host = new HostLink(0, "ABC123");
        host.Start();
        await host.SendCareerAsync([1]); // before the guest joins

        var received = new List<byte[]>();
        var gotTwo = new TaskCompletionSource();
        await using var guest = new GuestLink();
        guest.CareerReceived += data =>
        {
            lock (received)
            {
                received.Add(data);
                if (received.Count == 2)
                {
                    gotTwo.TrySetResult();
                }
            }
        };
        var connected = new TaskCompletionSource();
        host.GuestCountChanged += n => { if (n > 0) connected.TrySetResult(); };

        await guest.ConnectAsync("127.0.0.1", host.Port, "ABC123");
        await connected.Task.WaitAsync(Timeout);
        await host.SendCareerAsync([2, 2]);
        await gotTwo.Task.WaitAsync(Timeout);

        Assert.Equal([1], received[0]);
        Assert.Equal([2, 2], received[1]);
    }

    [Fact]
    public async Task A_wrong_session_code_is_rejected()
    {
        await using var host = new HostLink(0, "RIGHT1");
        host.Start();
        await using var guest = new GuestLink();

        var ex = await Assert.ThrowsAsync<InvalidOperationException>(
            () => guest.ConnectAsync("127.0.0.1", host.Port, "WRONG1"));
        Assert.Contains("wrong session code", ex.Message);
    }

    private sealed class RecordingGuest : IAsyncDisposable
    {
        private readonly List<byte[]> _received = [];
        private TaskCompletionSource _next = new(TaskCreationOptions.RunContinuationsAsynchronously);

        public RecordingGuest()
        {
            Link.CareerReceived += data =>
            {
                lock (_received)
                {
                    _received.Add(data);
                    _next.TrySetResult();
                }
            };
        }

        public GuestLink Link { get; } = new();

        public async Task<byte[]> WaitForCountAsync(int count)
        {
            while (true)
            {
                Task wait;
                lock (_received)
                {
                    if (_received.Count >= count)
                    {
                        return _received[count - 1];
                    }
                    _next = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
                    wait = _next.Task;
                }
                await wait.WaitAsync(Timeout);
            }
        }

        public ValueTask DisposeAsync() => Link.DisposeAsync();
    }

    private static async Task WaitForGuestsAsync(HostLink host, int count)
    {
        var deadline = DateTime.UtcNow + Timeout;
        while (host.GuestCount != count)
        {
            Assert.True(DateTime.UtcNow < deadline, $"Expected {count} guests, have {host.GuestCount}.");
            await Task.Delay(20);
        }
    }

    [Fact]
    public async Task Three_guests_all_get_every_career()
    {
        await using var host = new HostLink(0, "TRIO33");
        host.Start();
        await host.SendCareerAsync([1]);
        var guests = new[] { new RecordingGuest(), new RecordingGuest(), new RecordingGuest() };
        try
        {
            foreach (var g in guests)
            {
                await g.Link.ConnectAsync("127.0.0.1", host.Port, "TRIO33");
            }
            await WaitForGuestsAsync(host, 3);
            foreach (var g in guests)
            {
                Assert.Equal([1], await g.WaitForCountAsync(1));
            }

            await host.SendCareerAsync([2]);

            foreach (var g in guests)
            {
                Assert.Equal([2], await g.WaitForCountAsync(2));
            }
        }
        finally
        {
            foreach (var g in guests)
            {
                await g.DisposeAsync();
            }
        }
    }

    [Fact]
    public async Task A_fourth_guest_is_rejected()
    {
        await using var host = new HostLink(0, "FULL44");
        host.Start();
        var guests = new List<GuestLink>();
        try
        {
            for (var i = 0; i < HostLink.MaxGuests; i++)
            {
                var g = new GuestLink();
                guests.Add(g);
                await g.ConnectAsync("127.0.0.1", host.Port, "FULL44");
            }
            await using var fourth = new GuestLink();

            var ex = await Assert.ThrowsAsync<InvalidOperationException>(
                () => fourth.ConnectAsync("127.0.0.1", host.Port, "FULL44"));
            Assert.Contains("session full", ex.Message);
        }
        finally
        {
            foreach (var g in guests)
            {
                await g.DisposeAsync();
            }
        }
    }

    [Fact]
    public async Task A_guest_leaving_frees_its_place_and_the_others_keep_receiving()
    {
        await using var host = new HostLink(0, "LEAVE5");
        host.Start();
        await using var stays = new RecordingGuest();
        var leaves = new GuestLink();
        await stays.Link.ConnectAsync("127.0.0.1", host.Port, "LEAVE5");
        await leaves.ConnectAsync("127.0.0.1", host.Port, "LEAVE5");
        await WaitForGuestsAsync(host, 2);

        await leaves.DisposeAsync();
        await WaitForGuestsAsync(host, 1);
        await host.SendCareerAsync([7]);

        Assert.Equal([7], await stays.WaitForCountAsync(1));
    }

    [Fact]
    public async Task Host_to_guest_on_one_pc_with_two_save_folders()
    {
        // Issue #3's solo test: the host's career file changes, the guest's slot receives it.
        using var tmp = new TempDir();
        var hostSaves = tmp.Sub("host-saves");
        var guestSaves = tmp.Sub("guest-saves");
        var guestMod = tmp.Sub("guest-mod");
        File.WriteAllText(Path.Combine(guestSaves, GamePaths.CareerFile), "guest own");

        await using var host = new HostLink(0, "SOLO42");
        host.Start();
        using var watcher = new CareerWatcher(hostSaves);
        watcher.CareerChanged += data => _ = host.SendCareerAsync(data);
        watcher.Start();

        var journal = new SwapJournal(guestSaves, tmp.Sub("guest-state"));
        var bridge = new GameBridge(guestMod, guestSaves, () => false);
        journal.Begin();
        var delivered = new TaskCompletionSource<byte[]>();
        await using var guest = new GuestLink();
        guest.CareerReceived += data =>
        {
            bridge.Deliver(data);
            delivered.TrySetResult(data);
        };
        await guest.ConnectAsync("127.0.0.1", host.Port, "SOLO42");

        File.WriteAllText(Path.Combine(hostSaves, GamePaths.CareerFile), "host career day 7");
        await delivered.Task.WaitAsync(Timeout);
        Assert.Equal("host career day 7", File.ReadAllText(Path.Combine(guestSaves, GamePaths.CareerFile)));

        journal.Restore();
        Assert.Equal("guest own", File.ReadAllText(Path.Combine(guestSaves, GamePaths.CareerFile)));
    }
}
