using RockayCompanion.Core.Game;

namespace RockayCompanion.Tests;

public class SwapJournalTests
{
    private static string Career(string dir) => Path.Combine(dir, GamePaths.CareerFile);
    private static string CareerOld(string dir) => Path.Combine(dir, GamePaths.CareerOldFile);

    [Fact]
    public void Restore_puts_the_guest_career_back_after_the_host_career_replaced_it()
    {
        using var tmp = new TempDir();
        var saves = tmp.Sub("saves");
        File.WriteAllText(Career(saves), "guest");
        File.WriteAllText(CareerOld(saves), "guest-old");
        var journal = new SwapJournal(saves, tmp.Sub("state"));

        journal.Begin();
        File.WriteAllText(Career(saves), "host");
        File.WriteAllText(CareerOld(saves), "host");
        journal.Restore();

        Assert.Equal("guest", File.ReadAllText(Career(saves)));
        Assert.Equal("guest-old", File.ReadAllText(CareerOld(saves)));
        Assert.False(journal.IsActive);
    }

    [Fact]
    public void A_new_instance_after_a_crash_still_restores()
    {
        using var tmp = new TempDir();
        var saves = tmp.Sub("saves");
        var state = tmp.Sub("state");
        File.WriteAllText(Career(saves), "guest");
        new SwapJournal(saves, state).Begin();
        File.WriteAllText(Career(saves), "host");

        var afterRestart = new SwapJournal(saves, state);
        Assert.True(afterRestart.IsActive);
        afterRestart.Restore();

        Assert.Equal("guest", File.ReadAllText(Career(saves)));
    }

    [Fact]
    public void Begin_twice_keeps_the_first_backup()
    {
        using var tmp = new TempDir();
        var saves = tmp.Sub("saves");
        File.WriteAllText(Career(saves), "guest");
        var journal = new SwapJournal(saves, tmp.Sub("state"));

        journal.Begin();
        File.WriteAllText(Career(saves), "host");
        journal.Begin(); // e.g. Join pressed again in the same swap
        journal.Restore();

        Assert.Equal("guest", File.ReadAllText(Career(saves)));
    }

    [Fact]
    public void A_file_the_guest_did_not_have_is_removed_on_restore()
    {
        using var tmp = new TempDir();
        var saves = tmp.Sub("saves");
        File.WriteAllText(Career(saves), "guest");
        var journal = new SwapJournal(saves, tmp.Sub("state"));

        journal.Begin();
        File.WriteAllText(CareerOld(saves), "host");
        journal.Restore();

        Assert.False(File.Exists(CareerOld(saves)));
        Assert.Equal("guest", File.ReadAllText(Career(saves)));
    }

    [Fact]
    public void Restore_goes_to_the_backed_up_folder_even_if_the_caller_now_names_another()
    {
        using var tmp = new TempDir();
        var real = tmp.Sub("real-saves");
        var other = tmp.Sub("other-saves");
        var state = tmp.Sub("state");
        File.WriteAllText(Career(real), "guest");
        File.WriteAllText(Career(other), "fake host");
        new SwapJournal(real, state).Begin();
        File.WriteAllText(Career(real), "host");

        // e.g. the folder field was changed between Join and Restore
        new SwapJournal(other, state).Restore();

        Assert.Equal("guest", File.ReadAllText(Career(real)));
        Assert.Equal("fake host", File.ReadAllText(Career(other)));
    }

    [Fact]
    public void A_damaged_backup_is_not_restored_and_the_journal_stays()
    {
        using var tmp = new TempDir();
        var saves = tmp.Sub("saves");
        var state = tmp.Sub("state");
        File.WriteAllText(Career(saves), "guest");
        var journal = new SwapJournal(saves, state);

        journal.Begin();
        File.WriteAllText(Career(saves), "host");
        File.WriteAllText(Path.Combine(state, "guest-backup", GamePaths.CareerFile), "damaged");

        Assert.Throws<InvalidDataException>(journal.Restore);
        Assert.Equal("host", File.ReadAllText(Career(saves)));
        Assert.True(journal.IsActive);
    }
}
