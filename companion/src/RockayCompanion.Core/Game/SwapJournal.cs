using System.Security.Cryptography;
using System.Text.Json;

namespace RockayCompanion.Core.Game;

/// <summary>
/// Guest side. Backs up the guest's own career before the host's career replaces it, and puts it
/// back afterwards. The journal file on disk survives a crash, so a restart can still restore.
/// </summary>
public sealed class SwapJournal
{
    private const string JournalName = "swap-journal.json";

    private readonly string _saveDir;
    private readonly string _journalPath;
    private readonly string _backupDir;

    public SwapJournal(string saveDir, string stateDir)
    {
        _saveDir = saveDir;
        _journalPath = Path.Combine(stateDir, JournalName);
        _backupDir = Path.Combine(stateDir, "guest-backup");
    }

    public bool IsActive => File.Exists(_journalPath);

    /// <summary>
    /// Backs up the guest's career files. Does nothing when a swap is already active: the files on
    /// disk may already be the host's, and the backup from the first call is the guest's own.
    /// </summary>
    public void Begin()
    {
        if (IsActive)
        {
            return;
        }
        Directory.CreateDirectory(_backupDir);
        var entries = new List<JournalEntry>();
        foreach (var name in GamePaths.CareerFiles)
        {
            var source = Path.Combine(_saveDir, name);
            var backup = Path.Combine(_backupDir, name);
            if (File.Exists(source))
            {
                File.Copy(source, backup, overwrite: true);
                entries.Add(new JournalEntry(name, Hash(backup)));
            }
            else
            {
                File.Delete(backup);
                entries.Add(new JournalEntry(name, null));
            }
        }
        var journal = new Journal(DateTimeOffset.Now, entries, _saveDir);
        // Written last: only a complete backup counts as an active swap.
        GamePaths.WriteAtomic(_journalPath, JsonSerializer.SerializeToUtf8Bytes(journal));
    }

    /// <summary>Puts the guest's own career back. Only call it while the game is not running.</summary>
    public void Restore()
    {
        if (!IsActive)
        {
            return;
        }
        var journal = JsonSerializer.Deserialize<Journal>(File.ReadAllBytes(_journalPath))
                      ?? throw new InvalidDataException("Empty swap journal.");
        // Restore where the backup came from, whatever folder the caller has now; journals from
        // 0.1.0 have no folder and use the caller's.
        var saveDir = journal.SaveDir ?? _saveDir;
        foreach (var entry in journal.Files)
        {
            var target = Path.Combine(saveDir, entry.Name);
            var backup = Path.Combine(_backupDir, entry.Name);
            if (entry.Sha256 is null)
            {
                File.Delete(target);
                continue;
            }
            if (Hash(backup) != entry.Sha256)
            {
                throw new InvalidDataException($"Backup of {entry.Name} does not match the journal; not restoring.");
            }
            File.Copy(backup, target + ".tmp", overwrite: true);
            File.Move(target + ".tmp", target, overwrite: true);
            if (Hash(target) != entry.Sha256)
            {
                throw new IOException($"Restored {entry.Name} does not match its backup.");
            }
        }
        File.Delete(_journalPath);
    }

    private static string Hash(string path)
    {
        using var fs = File.OpenRead(path);
        return Convert.ToHexString(SHA256.HashData(fs));
    }

    private sealed record JournalEntry(string Name, string? Sha256);

    private sealed record Journal(DateTimeOffset Created, List<JournalEntry> Files, string? SaveDir = null);
}
