using System.Diagnostics;

namespace RockayCompanion.Core.Game;

public static class GamePaths
{
    public const string CareerFile = "CareerSlot_SaveName.sav";
    public const string CareerOldFile = "CareerSlot_SaveName_old.sav";
    public const string ProcessName = "CrimeBoss-Win64-Shipping";

    /// <summary>Both files the game keeps for a normal (non story mode) career.</summary>
    public static readonly string[] CareerFiles = [CareerFile, CareerOldFile];

    public static string DefaultSaveDir => Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.UserProfile),
        "Saved Games", "CrimeBoss", "Steam", "Saved", "SaveGames");

    public static string StateDir => Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "RockayCompanion");

    public static bool IsGameRunning()
    {
        var processes = Process.GetProcessesByName(ProcessName);
        foreach (var p in processes)
        {
            p.Dispose();
        }
        return processes.Length > 0;
    }

    /// <summary>Writes to a temporary file first so readers never see half a file.</summary>
    public static void WriteAtomic(string path, byte[] data)
    {
        var tmp = path + ".tmp";
        File.WriteAllBytes(tmp, data);
        File.Move(tmp, path, overwrite: true);
    }

    /// <summary>Reads a file the game may be writing, retrying while it is locked.</summary>
    public static async Task<byte[]> ReadSharedAsync(string path, CancellationToken ct = default)
    {
        for (var attempt = 0; ; attempt++)
        {
            try
            {
                await using var fs = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete);
                using var ms = new MemoryStream();
                await fs.CopyToAsync(ms, ct);
                return ms.ToArray();
            }
            catch (IOException) when (attempt < 10 && File.Exists(path))
            {
                await Task.Delay(200, ct);
            }
        }
    }
}
