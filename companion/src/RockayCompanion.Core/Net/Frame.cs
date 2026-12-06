using System.Buffers.Binary;

namespace RockayCompanion.Core.Net;

public enum FrameType : byte
{
    Hello = 1,   // guest -> host: session code (UTF-8)
    Welcome = 2, // host -> guest: accepted
    Reject = 3,  // host -> guest: reason (UTF-8), then the host closes
    Career = 4,  // host -> guest: the career .sav bytes
}

public sealed record Frame(FrameType Type, byte[] Payload);

/// <summary>One type byte, a little-endian int32 length, then the payload.</summary>
public static class FrameCodec
{
    public const int MaxPayload = 8 * 1024 * 1024;

    public static async Task WriteAsync(Stream stream, Frame frame, CancellationToken ct = default)
    {
        var header = new byte[5];
        header[0] = (byte)frame.Type;
        BinaryPrimitives.WriteInt32LittleEndian(header.AsSpan(1), frame.Payload.Length);
        await stream.WriteAsync(header, ct);
        await stream.WriteAsync(frame.Payload, ct);
        await stream.FlushAsync(ct);
    }

    /// <summary>Returns null when the other side closed the connection cleanly.</summary>
    public static async Task<Frame?> ReadAsync(Stream stream, CancellationToken ct = default)
    {
        var header = new byte[5];
        if (!await ReadExactlyOrEndAsync(stream, header, ct))
        {
            return null;
        }
        var length = BinaryPrimitives.ReadInt32LittleEndian(header.AsSpan(1));
        if (length < 0 || length > MaxPayload)
        {
            throw new InvalidDataException($"Frame length {length} is out of range.");
        }
        var payload = new byte[length];
        if (!await ReadExactlyOrEndAsync(stream, payload, ct))
        {
            throw new EndOfStreamException("Connection closed inside a frame.");
        }
        return new Frame((FrameType)header[0], payload);
    }

    private static async Task<bool> ReadExactlyOrEndAsync(Stream stream, byte[] buffer, CancellationToken ct)
    {
        var read = 0;
        while (read < buffer.Length)
        {
            var n = await stream.ReadAsync(buffer.AsMemory(read), ct);
            if (n == 0)
            {
                return read == 0 && buffer.Length > 0 ? false : throw new EndOfStreamException();
            }
            read += n;
        }
        return true;
    }
}
