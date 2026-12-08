namespace RockayCompanion.Core.Game;

/// <summary>
/// Guest side. Hands a host career to the RockayLiveSync mod through files in its mod folder:
/// <c>edited.sav</c> is the career its full mirror installs, <c>companion\command.txt</c> asks for
/// the mirror and <c>companion\ack.txt</c> is the mod's answer. Lines are <c>key=value</c>.
/// </summary>
public sealed class GameBridge
{
    private readonly string _modDir;
    private readonly string _saveDir;
    private readonly Func<bool> _isGameRunning;

    public GameBridge(string modDir, string saveDir, Func<bool> isGameRunning)
    {
        _modDir = modDir;
        _saveDir = saveDir;
        _isGameRunning = isGameRunning;
    }

    private string BridgeDir => Path.Combine(_modDir, "companion");
    public string CommandPath => Path.Combine(BridgeDir, "command.txt");
    public string AckPath => Path.Combine(BridgeDir, "ack.txt");

    /// <summary>
    /// With the game closed the career goes straight into the save slot, so Continue loads it.
    /// With the game open the mod mirrors it once the campaign map is up.
    /// </summary>
    public DeliveryResult Deliver(byte[] career)
    {
        if (!Directory.Exists(_modDir))
        {
            throw new DirectoryNotFoundException($"RockayLiveSync mod folder not found: {_modDir}");
        }
        Directory.CreateDirectory(BridgeDir);
        GamePaths.WriteAtomic(Path.Combine(_modDir, "edited.sav"), career);
        if (!_isGameRunning())
        {
            foreach (var name in GamePaths.CareerFiles)
            {
                GamePaths.WriteAtomic(Path.Combine(_saveDir, name), career);
            }
            return new DeliveryResult(Installed: true, Seq: null);
        }
        // The mirror redraws the top bar's soldier counts from edited.txt; the player manager's
        // Army can't be read back from Lua (experiment 009), so take them from the host's career.
        (int Army, int Available)? army = null;
        string? armyError = null;
        try
        {
            army = CareerSave.ReadArmy(career);
            GamePaths.WriteAtomic(Path.Combine(_modDir, "edited.txt"), System.Text.Encoding.ASCII.GetBytes(
                $"army={army.Value.Army}\navailableArmy={army.Value.Available}\n"));
        }
        catch (Exception ex) when (ex is InvalidDataException or System.Text.Json.JsonException
                                       or KeyNotFoundException or InvalidOperationException or FormatException)
        {
            armyError = ex.Message;
        }
        var seq = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds().ToString();
        GamePaths.WriteAtomic(CommandPath, System.Text.Encoding.ASCII.GetBytes($"seq={seq}\nop=mirror\n"));
        return new DeliveryResult(Installed: false, Seq: seq, army, armyError);
    }

    /// <summary>
    /// <c>companion\session.txt</c> (<c>role=guest</c>) tells the mod that the save slot holds the
    /// host's career, so the debrief's Continue may take the guest straight back to the campaign
    /// (issue #12). Present only while this companion runs a guest session.
    /// </summary>
    public string SessionPath => Path.Combine(BridgeDir, "session.txt");

    public void SetGuestSession(bool active)
    {
        if (active)
        {
            Directory.CreateDirectory(BridgeDir);
            GamePaths.WriteAtomic(SessionPath, "role=guest\n"u8.ToArray());
        }
        else if (File.Exists(SessionPath))
        {
            File.Delete(SessionPath);
        }
    }

    public Ack? ReadAck()
    {
        try
        {
            var values = ParseKeyValues(File.ReadAllText(AckPath));
            return values.TryGetValue("seq", out var seq)
                ? new Ack(seq, values.GetValueOrDefault("ok") == "true")
                : null;
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
        {
            return null;
        }
    }

    public static Dictionary<string, string> ParseKeyValues(string text)
    {
        var values = new Dictionary<string, string>();
        foreach (var line in text.Split('\n'))
        {
            var eq = line.IndexOf('=');
            if (eq > 0)
            {
                values[line[..eq].Trim()] = line[(eq + 1)..].Trim();
            }
        }
        return values;
    }
}

public sealed record DeliveryResult(
    bool Installed,
    string? Seq,
    (int Army, int Available)? Army = null,
    string? ArmyError = null);

public sealed record Ack(string Seq, bool Ok);
