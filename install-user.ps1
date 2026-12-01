# ==========================================
# Apps, die im Benutzer-Kontext installiert werden muessen (KEIN Admin!)
# Spotify verweigert Admin, die anderen landen sonst im falschen Profil.
#
# Wird von install.ps1 automatisch als geplante Aufgabe gestartet.
# Manuell: normale (nicht-Admin) PowerShell ->
#   Set-ExecutionPolicy Bypass -Scope Process -Force; .\install-user.ps1
# ==========================================
param(
    [string] $LogDatei,
    [string] $FertigDatei   # install.ps1 wartet auf diese Datei
)

. "$PSScriptRoot\common.ps1"

if ($LogDatei) { Start-Transcript -Path $LogDatei | Out-Null }

$userApps = @(
    "Spotify.Spotify",
    "Discord.Discord",
    @{ Id = "9NKSQGP7F2NH"; Source = "msstore" },   # WhatsApp (nur noch im Microsoft Store)
    "Anthropic.Claude",
    "Ollama.Ollama"
)

try {
    if (Test-Admin) {
        Write-Warning "Dieses Script bitte OHNE Administrator-Rechte starten (Spotify verweigert sonst)."
        $script:Ergebnisse.Add([pscustomobject]@{ Paket = 'install-user.ps1'; Ok = $false; Status = 'lief als Admin' })
    } else {
        Initialize-Winget
        Write-Host "=== User-Apps ===" -ForegroundColor Green
        foreach ($a in $userApps) { Install-App $a }
    }
} catch {
    $script:Ergebnisse.Add([pscustomobject]@{ Paket = 'install-user.ps1'; Ok = $false; Status = $_.Exception.Message })
} finally {
    if ($FertigDatei) {
        $script:Ergebnisse | ForEach-Object { "{0}`t{1}`t{2}" -f $_.Paket, $_.Ok, $_.Status } |
            Set-Content -Path $FertigDatei -Encoding UTF8
    } else {
        Show-Zusammenfassung 'User-Apps'
    }
    if ($LogDatei) { Stop-Transcript | Out-Null }
}
