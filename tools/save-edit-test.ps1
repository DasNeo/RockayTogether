# Swap an edited career save in, or restore the backup. Run with the game closed.
#   .\tools\save-edit-test.ps1 -Install    copies the edited career over CareerSlot_SaveName(.sav/_old.sav)
#   .\tools\save-edit-test.ps1 -Restore    copies all .sav files back from the verified backup
param(
    [switch]$Install,
    [switch]$Restore,
    [string]$Edited = "$PSScriptRoot\..\.local\save-edit-2026-12-01\CareerSlot_SaveName.sav",
    [string]$Backup = "$PSScriptRoot\..\.local\backups\pre-save-edit-2026-12-01\CrimeBoss\Steam\Saved\SaveGames"
)
$ErrorActionPreference = "Stop"
$live = Join-Path $env:USERPROFILE "Saved Games\CrimeBoss\Steam\Saved\SaveGames"

if (Get-Process | Where-Object { $_.ProcessName -match "CrimeBoss" }) {
    throw "Close Crime Boss first."
}
if ($Install -eq $Restore) { throw "Pass exactly one of -Install or -Restore." }

if ($Install) {
    # Both copies, so a rejected file cannot silently fall back to the unedited _old copy.
    Copy-Item $Edited (Join-Path $live "CareerSlot_SaveName.sav") -Force
    Copy-Item $Edited (Join-Path $live "CareerSlot_SaveName_old.sav") -Force
    Write-Output "Edited career installed."
}
if ($Restore) {
    foreach ($name in "CareerSlot_SaveName.sav", "CareerSlot_SaveName_old.sav",
                      "AccountSlot.sav", "AccountSlot_old.sav",
                      "QuickplaySlot.sav", "QuickplaySlot_old.sav") {
        Copy-Item (Join-Path $Backup $name) (Join-Path $live $name) -Force
    }
    Write-Output "Backup restored."
}
Get-ChildItem $live -Filter *.sav | Select-Object Name, Length, LastWriteTime
