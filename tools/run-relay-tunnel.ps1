# Run the Rockay Together relay on this PC and make it reachable over HTTPS through a
# Cloudflare Tunnel: no port forwarding, works behind DS-Lite / carrier-grade NAT.
# Needs cloudflared (winget install Cloudflare.cloudflared).
#   .\tools\run-relay-tunnel.ps1                     quick tunnel: random https://*.trycloudflare.com
#                                                    address, new on every start, no account needed
#   .\tools\run-relay-tunnel.ps1 -TunnelName relay   named tunnel with a fixed address (needs a
#                                                    Cloudflare account and a domain; see
#                                                    docs/installation.md)
# The relay runs in its own console window; Ctrl+C here stops the tunnel and the relay.
param(
    [int]$Port = 5238,
    [string]$TunnelName,
    [switch]$SkipBuild
)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$project = Join-Path $root "companion\src\RockayCompanion.Relay\RockayCompanion.Relay.csproj"
$out = Join-Path $root ".local\relay-publish"
$local = "http://127.0.0.1:$Port"

if (-not (Get-Command cloudflared -ErrorAction SilentlyContinue)) {
    throw "cloudflared not found. Install it (winget install Cloudflare.cloudflared) and open a new console."
}

if (-not $SkipBuild -or -not (Test-Path (Join-Path $out "RockayCompanion.Relay.dll"))) {
    dotnet publish $project -c Release -o $out -p:DebugType=none
    if ($LASTEXITCODE -ne 0) { throw "dotnet publish failed." }
}

$relay = Start-Process dotnet -ArgumentList "RockayCompanion.Relay.dll", "--urls", $local `
    -WorkingDirectory $out -PassThru
try {
    $up = $false
    for ($i = 0; $i -lt 20 -and -not $up; $i++) {
        Start-Sleep -Milliseconds 500
        try { $up = (Invoke-WebRequest $local -UseBasicParsing -TimeoutSec 2).StatusCode -eq 200 } catch { }
    }
    if (-not $up) { throw "The relay did not answer at $local; see its window." }
    Write-Output "Relay up at $local."

    if ($TunnelName) {
        Write-Output "Starting tunnel '$TunnelName'. The companion's relay address is your tunnel's hostname."
        cloudflared tunnel run --url $local $TunnelName
    }
    else {
        Write-Output "Starting a quick tunnel. Put the https://...trycloudflare.com address it prints into"
        Write-Output "the companion (Settings > Relay address) on the host and every guest."
        cloudflared tunnel --no-autoupdate --url $local
    }
}
finally {
    if (-not $relay.HasExited) { Stop-Process -Id $relay.Id }
    Write-Output "Relay stopped."
}
