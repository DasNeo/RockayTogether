using System.Text.Json;
using RockayCompanion.Core.Game;

namespace RockayCompanion.Core;

public sealed class CompanionSettings
{
    public bool IsHost { get; set; } = true;
    public string HostAddress { get; set; } = "127.0.0.1";
    public int Port { get; set; } = 27777;
    public string SessionCode { get; set; } = "";
    // Separate per mode, so a host and a guest copy on one PC (the solo test) do not overwrite
    // each other's folder through the shared settings file.
    public string HostSaveDir { get; set; } = GamePaths.DefaultSaveDir;
    public string GuestSaveDir { get; set; } = GamePaths.DefaultSaveDir;
    public string ModDir { get; set; } =
        @"C:\Program Files (x86)\Steam\steamapps\common\CrimeBossRockayCity\CrimeBoss\Binaries\Win64\Mods\RockayLiveSync";

    private static string FilePath => Path.Combine(GamePaths.StateDir, "settings.json");

    public static CompanionSettings Load()
    {
        try
        {
            return JsonSerializer.Deserialize<CompanionSettings>(File.ReadAllText(FilePath)) ?? new CompanionSettings();
        }
        catch (Exception ex) when (ex is IOException or JsonException or UnauthorizedAccessException)
        {
            return new CompanionSettings();
        }
    }

    public void Save()
    {
        Directory.CreateDirectory(GamePaths.StateDir);
        GamePaths.WriteAtomic(FilePath, JsonSerializer.SerializeToUtf8Bytes(this, new JsonSerializerOptions { WriteIndented = true }));
    }
}
