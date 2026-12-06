using System.Text.Json;
using RockayCompanion.Core.Game;

namespace RockayCompanion.Core;

public sealed class CompanionSettings
{
    public bool IsHost { get; set; } = true;
    public string HostAddress { get; set; } = "127.0.0.1";
    public int Port { get; set; } = 27777;
    public string SessionCode { get; set; } = "";
    public string SaveDir { get; set; } = GamePaths.DefaultSaveDir;
    public string ModDir { get; set; } =
        @"C:\Program Files (x86)\Steam\steamapps\common\Crime Boss Rockay City\CrimeBoss\Binaries\Win64\Mods\RockayLiveSync";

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
