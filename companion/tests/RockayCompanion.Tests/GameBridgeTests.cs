using RockayCompanion.Core.Game;

namespace RockayCompanion.Tests;

public class GameBridgeTests
{
    [Fact]
    public void The_guest_session_marker_tells_the_mod_while_a_session_runs()
    {
        using var tmp = new TempDir();
        var mod = tmp.Sub("mod");
        var bridge = new GameBridge(mod, tmp.Sub("saves"), () => true);

        bridge.SetGuestSession(true);
        Assert.Equal("guest", GameBridge.ParseKeyValues(File.ReadAllText(bridge.SessionPath))["role"]);

        bridge.SetGuestSession(false);
        Assert.False(File.Exists(bridge.SessionPath));
        bridge.SetGuestSession(false); // already gone: no error
    }

    [Fact]
    public void With_the_game_closed_the_career_goes_straight_into_the_slot()
    {
        using var tmp = new TempDir();
        var mod = tmp.Sub("mod");
        var saves = tmp.Sub("saves");
        var bridge = new GameBridge(mod, saves, () => false);

        var result = bridge.Deliver([1, 2, 3]);

        Assert.True(result.Installed);
        Assert.Equal([1, 2, 3], File.ReadAllBytes(Path.Combine(saves, GamePaths.CareerFile)));
        Assert.Equal([1, 2, 3], File.ReadAllBytes(Path.Combine(saves, GamePaths.CareerOldFile)));
        Assert.Equal([1, 2, 3], File.ReadAllBytes(Path.Combine(mod, "edited.sav")));
        Assert.False(File.Exists(bridge.CommandPath));
    }

    [Fact]
    public void With_the_game_running_the_mod_is_asked_to_mirror_and_the_slot_is_untouched()
    {
        using var tmp = new TempDir();
        var mod = tmp.Sub("mod");
        var saves = tmp.Sub("saves");
        var bridge = new GameBridge(mod, saves, () => true);

        var result = bridge.Deliver([9]);

        Assert.False(result.Installed);
        Assert.False(File.Exists(Path.Combine(saves, GamePaths.CareerFile)));
        Assert.Equal([9], File.ReadAllBytes(Path.Combine(mod, "edited.sav")));
        var command = GameBridge.ParseKeyValues(File.ReadAllText(bridge.CommandPath));
        Assert.Equal(result.Seq, command["seq"]);
        Assert.Equal("mirror", command["op"]);
    }

    [Fact]
    public void Ack_written_by_the_mod_is_read()
    {
        using var tmp = new TempDir();
        var bridge = new GameBridge(tmp.Sub("mod"), tmp.Sub("saves"), () => true);
        Assert.Null(bridge.ReadAck());

        Directory.CreateDirectory(Path.GetDirectoryName(bridge.AckPath)!);
        File.WriteAllText(bridge.AckPath, "seq=42\nok=true\n");

        Assert.Equal(new Ack("42", true), bridge.ReadAck());
    }

    [Fact]
    public void A_missing_mod_folder_is_an_error()
    {
        using var tmp = new TempDir();
        var bridge = new GameBridge(Path.Combine(tmp.Path, "missing"), tmp.Sub("saves"), () => false);

        Assert.Throws<DirectoryNotFoundException>(() => bridge.Deliver([1]));
    }
}
