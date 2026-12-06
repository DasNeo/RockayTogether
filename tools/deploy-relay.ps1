# Deploy the Rockay Together relay to Azure App Service, Free tier (F1, Linux).
# Needs the Azure CLI (winget install Microsoft.AzureCLI) and `az login` first.
#   .\tools\deploy-relay.ps1                       create everything (first time) and deploy
#   .\tools\deploy-relay.ps1 -SkipCreate           deploy a new build to the existing app
# The app name is global on azurewebsites.net; if it is taken, pass -AppName and put the
# resulting https://<name>.azurewebsites.net into the companion (Settings > Relay address).
param(
    [string]$AppName = "rockay-together-relay",
    [string]$ResourceGroup = "rockay-together",
    [string]$Location = "westeurope",
    [switch]$SkipCreate
)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$project = Join-Path $root "companion\src\RockayCompanion.Relay\RockayCompanion.Relay.csproj"
$out = Join-Path $root ".local\relay-publish"
$zip = Join-Path $root ".local\relay-publish.zip"

function Invoke-Az {
    az @args
    if ($LASTEXITCODE -ne 0) { throw "az $($args -join ' ') failed." }
}

if (-not (Get-Command az -ErrorAction SilentlyContinue)) {
    throw "Azure CLI not found. Install it (winget install Microsoft.AzureCLI), then run az login."
}
az account show --output none 2>$null
if ($LASTEXITCODE -ne 0) { throw "Not logged in. Run az login first." }

if (-not $SkipCreate) {
    Invoke-Az group create --name $ResourceGroup --location $Location --output none
    Invoke-Az appservice plan create --resource-group $ResourceGroup --name "$AppName-plan" `
        --sku F1 --is-linux --output none
    Invoke-Az webapp create --resource-group $ResourceGroup --plan "$AppName-plan" --name $AppName `
        --runtime "DOTNETCORE:10.0" --output none
    # SignalR prefers WebSockets; without them it falls back to slower transports.
    Invoke-Az webapp config set --resource-group $ResourceGroup --name $AppName `
        --web-sockets-enabled true --output none
    Invoke-Az webapp update --resource-group $ResourceGroup --name $AppName --https-only true --output none
}

if (Test-Path $out) { Remove-Item $out -Recurse -Force }
if (Test-Path $zip) { Remove-Item $zip -Force }
dotnet publish $project -c Release -o $out -p:DebugType=none
if ($LASTEXITCODE -ne 0) { throw "dotnet publish failed." }
Compress-Archive -Path (Join-Path $out "*") -DestinationPath $zip
Invoke-Az webapp deploy --resource-group $ResourceGroup --name $AppName --src-path $zip --type zip --output none

$url = "https://$AppName.azurewebsites.net/"
Write-Output "Deployed. Checking $url (the free tier can take a minute to wake up)..."
for ($i = 0; $i -lt 12; $i++) {
    try {
        $answer = (Invoke-WebRequest $url -UseBasicParsing -TimeoutSec 20).Content
        Write-Output $answer
        return
    }
    catch {
        Start-Sleep -Seconds 10
    }
}
throw "The relay did not answer at $url; see the app's log stream in the Azure portal."
