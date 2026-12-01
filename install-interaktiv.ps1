# ==========================================
# Installer, die trotz --silent evtl. ein Fenster oder einen Dialog zeigen
# (eigene Launcher-UI, Treiber-Abfrage, startet nach Installation den Client).
# Laufen deshalb ganz am Ende von install.ps1 - oder einzeln als Admin:
#   Set-ExecutionPolicy Bypass -Scope Process -Force; .\install-interaktiv.ps1
# ==========================================
param(
    [switch] $AlsTeil   # gesetzt, wenn install.ps1 dieses Script einbindet
)

. "$PSScriptRoot\common.ps1"

if (-not (Test-Admin)) {
    Write-Warning "Bitte als Administrator starten!"
    if (-not $AlsTeil) { exit 1 } else { return }
}
if (-not $AlsTeil) { Initialize-Winget }

$nichtStill = @(
    @{ Id = "Blizzard.BattleNet"; Args = @('--location', 'C:\Program Files (x86)\Battle.net') },  # braucht festen Pfad
    "RockstarGames.Launcher",
    "RiotGames.LeagueOfLegends.EUW",   # installiert den Riot Client mit, oeffnet ihn danach
    "Oracle.VirtualBox",               # kann "Treiber installieren?" fragen
    "Google.PlayGames"
)

Write-Host "`n=== Nicht ganz stille Installer ===" -ForegroundColor Green
Write-Host "Falls sich ein Fenster oeffnet: bestaetigen bzw. schliessen, danach geht es weiter." -ForegroundColor Yellow
foreach ($a in $nichtStill) { Install-App $a }

if (-not $AlsTeil) { Show-Zusammenfassung 'Nicht stille Installer' }
