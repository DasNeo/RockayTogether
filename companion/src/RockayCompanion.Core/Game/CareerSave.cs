using System.IO.Compression;
using System.Text;
using System.Text.Json;

namespace RockayCompanion.Core.Game;

/// <summary>
/// Reads a Crime Boss career .sav: a GVAS file whose <c>SaveDataCompressedBuffer</c> holds a zlib
/// stream of a 4-byte length plus JSON (see tools/save-decode.js and experiment 005). Read-only.
/// </summary>
public static class CareerSave
{
    private static readonly byte[] BufferProperty = Encoding.ASCII.GetBytes("SaveDataCompressedBuffer");
    private static readonly byte[] ByteProperty = Encoding.ASCII.GetBytes("ByteProperty\0");

    public static JsonDocument Decode(byte[] save)
    {
        if (save.Length < 4 || Encoding.ASCII.GetString(save, 0, 4) != "GVAS")
        {
            throw new InvalidDataException("Not a GVAS file.");
        }
        var property = save.AsSpan().IndexOf(BufferProperty);
        if (property < 0)
        {
            throw new InvalidDataException("No SaveDataCompressedBuffer property.");
        }
        var (start, count) = FindBuffer(save, property);
        using var zlib = new ZLibStream(new MemoryStream(save, start, count), CompressionMode.Decompress);
        using var raw = new MemoryStream();
        zlib.CopyTo(raw);
        var json = Encoding.UTF8.GetString(raw.GetBuffer(), 4, (int)raw.Length - 4).TrimEnd('\0');
        return JsonDocument.Parse(json);
    }

    /// <summary>All soldiers and available soldiers, as the campaign's top bar shows them.</summary>
    public static (int Army, int Available) ReadArmy(byte[] save)
    {
        using var doc = Decode(save);
        var player = doc.RootElement.GetProperty("playerManagerData");
        return (player.GetProperty("army").GetInt32(), player.GetProperty("availableArmy").GetInt32());
    }

    /// <summary>
    /// The property is an ArrayProperty of ByteProperty: after the inner type name come a one-byte
    /// GUID flag, an int32 byte count and the bytes (same layout as tools/save-encode.js); the bytes
    /// are an int32 uncompressed length followed by the zlib stream. Scanning
    /// for a zlib header instead can hit a false match earlier in the property.
    /// </summary>
    private static (int Start, int Count) FindBuffer(byte[] data, int property)
    {
        var inner = data.AsSpan(property).IndexOf(ByteProperty);
        if (inner < 0)
        {
            throw new InvalidDataException("SaveDataCompressedBuffer is not a byte array.");
        }
        var countOffset = property + inner + ByteProperty.Length + 1;
        if (countOffset + 4 > data.Length)
        {
            throw new InvalidDataException("SaveDataCompressedBuffer is truncated.");
        }
        // The array's bytes start with an int32 uncompressed length, then the zlib stream.
        var count = BitConverter.ToInt32(data, countOffset);
        var start = countOffset + 4 + 4;
        if (count <= 4 || countOffset + 4 + count > data.Length || data[start] != 0x78)
        {
            throw new InvalidDataException($"SaveDataCompressedBuffer has an unexpected layout (count {count}).");
        }
        return (start, count - 4);
    }
}
