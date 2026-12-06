# Publish the companion as a single RockayCompanion.exe for a PC without the .NET SDK (the guest).
#   .\tools\publish-companion.ps1                 framework-dependent: the other PC needs the
#                                                 .NET 10 Desktop Runtime (x64) installed once
#   .\tools\publish-companion.ps1 -SelfContained  runs anywhere, much larger; the first run
#                                                 downloads the .NET runtime pack via NuGet
# Output: .local\companion-publish\RockayCompanion.exe (local only; share it privately).
param([switch]$SelfContained)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$out = Join-Path $root ".local\companion-publish"
$project = Join-Path $root "companion\src\RockayCompanion\RockayCompanion.csproj"

if (Test-Path $out) { Remove-Item $out -Recurse -Force }
$selfContainedValue = if ($SelfContained) { "true" } else { "false" }
dotnet publish $project -c Release -r win-x64 -o $out `
    -p:SelfContained=$selfContainedValue `
    -p:PublishSingleFile=true `
    -p:IncludeNativeLibrariesForSelfExtract=true `
    -p:DebugType=none
if ($LASTEXITCODE -ne 0) { throw "dotnet publish failed." }

Get-ChildItem $out | Select-Object Name, @{ n = "MB"; e = { [math]::Round($_.Length / 1MB, 1) } }
