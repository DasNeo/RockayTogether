using System.IO.Compression;
using System.Text;
using RockayCompanion.Core.Game;

namespace RockayCompanion.Tests;

public class CareerSaveTests
{
    /// <summary>A synthetic save in the real layout: GVAS header, the property, zlib(len + JSON + NUL).</summary>
    internal static byte[] MakeSave(string json)
    {
        var payload = Encoding.UTF8.GetBytes(json + "\0");
        using var compressed = new MemoryStream();
        using (var z = new ZLibStream(compressed, CompressionLevel.Optimal, leaveOpen: true))
        {
            z.Write(BitConverter.GetBytes(payload.Length));
            z.Write(payload);
        }
        using var save = new MemoryStream();
        save.Write(Encoding.ASCII.GetBytes("GVAS"));
        save.Write(new byte[40]); // header bytes the reader skips
        save.Write(Encoding.ASCII.GetBytes("SaveDataCompressedBuffer\0"));
        save.Write(new byte[4]);
        save.Write(Encoding.ASCII.GetBytes("ArrayProperty\0"));
        // int64 size and int32 length; the bytes include a 0x78 0x9C pair that a header scan would
        // take for the start of the stream (the bug real saves hit before the layout parser).
        save.Write([0x78, 0x9C, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]);
        save.Write(Encoding.ASCII.GetBytes("ByteProperty\0"));
        save.Write([0]); // GUID flag
        var data = compressed.ToArray();
        save.Write(BitConverter.GetBytes(data.Length + 4)); // byte count covers the next int32 too
        save.Write(BitConverter.GetBytes(payload.Length + 4)); // uncompressed length
        save.Write(data);
        save.Write(new byte[8]); // trailing GVAS bytes
        return save.ToArray();
    }

    [Fact]
    public void Reads_the_soldier_counts_from_the_player_manager()
    {
        var save = MakeSave("""{"saveSlot":"x","playerManagerData":{"army":150,"availableArmy":96,"armyTier":"Low"}}""");

        Assert.Equal((150, 96), CareerSave.ReadArmy(save));
    }

    [Fact]
    public void A_file_that_is_not_a_save_is_refused()
    {
        Assert.Throws<InvalidDataException>(() => CareerSave.Decode([1, 2, 3, 4, 5]));
    }

    [Fact]
    public void The_bridge_writes_the_counts_before_asking_for_the_mirror()
    {
        using var tmp = new TempDir();
        var mod = tmp.Sub("mod");
        var bridge = new GameBridge(mod, tmp.Sub("saves"), () => true);

        var result = bridge.Deliver(MakeSave("""{"playerManagerData":{"army":30,"availableArmy":12}}"""));

        Assert.Equal((30, 12), result.Army);
        var side = GameBridge.ParseKeyValues(File.ReadAllText(Path.Combine(mod, "edited.txt")));
        Assert.Equal("30", side["army"]);
        Assert.Equal("12", side["availableArmy"]);
        Assert.True(File.Exists(bridge.CommandPath));
    }

    [Fact]
    public void Unreadable_counts_do_not_stop_the_mirror()
    {
        using var tmp = new TempDir();
        var bridge = new GameBridge(tmp.Sub("mod"), tmp.Sub("saves"), () => true);

        var result = bridge.Deliver([9]);

        Assert.Null(result.Army);
        Assert.NotNull(result.ArmyError);
        Assert.True(File.Exists(bridge.CommandPath));
    }
}
