# 1. Administrator-Rechte prüfen
if (!([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Warning "Bitte starte PowerShell als Administrator und führe das Script erneut aus!"
    exit
}

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "  Automatisches Windows Setup-Script      " -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

# 2. Hilfsfunktion für die Ja/Nein Abfrage
function Confirm-Installation ($GroupName) {
    while ($true) {
        $response = Read-Host "Möchtest du '$GroupName' installieren? (j/n)"
        if ($response -match "^[jJ]$") { return $true }
        if ($response -match "^[nN]$") { return $false }
    }
}

# 3. Programm-Gruppen definieren (Winget IDs)
$packages = [ordered]@{
    "Basis & Browser" = @(
        "7zip.7zip",
        "Mozilla.Firefox",
        "Google.Chrome",
        "WhatsApp.WhatsApp",
        "Spotify.Spotify",
        "Microsoft.Office",
        "Microsoft.Teams"
    )
    "Entwicklung" = @(
        "Docker.DockerDesktop",
        "Neovim.Neovim",
        "Oracle.VirtualBox",
        "PuTTY.PuTTY",
        "MSYS2.MSYS2",
        "Python.Python.3.12",
        "OpenJS.NodeJS",
        "Microsoft.VisualStudio.2022.Community",
        "Microsoft.VisualStudioCode",
        "Postman.Postman",
        "ArduinoSA.IDE.stable",
        "Git.Git",
        "Rustlang.Rustup"
    )
    "Gaming & Kommunikation" = @(
        "Valve.Steam",
        "EpicGames.EpicGamesLauncher",
        "Discord.Discord",
        "Blizzard.BattleNet",
        "Ubisoft.Connect",
        "RockstarGames.Launcher",
        "RiotGames.RiotClient",
        "TeamSpeakSystems.TeamSpeakClient",
        "Mojang.MinecraftLauncher"
    )
    "System-Tools & Hardware" = @(
        "CrystalDewWorld.CrystalDiskInfo",
        "Elgato.4KCaptureUtility",
        "Guru3D.Afterburner",
        "MSI.Kombustor.4",
        "Insecure.Nmap",
        "JAMSoftware.TreeSize.Free"
    )
}

# --- PHASE 1: KONFIGURATION (Hier musst du tippen) ---
Write-Host "--- PHASE 1: Konfiguration ---" -ForegroundColor Yellow
$selections = @{}

# Für jede Gruppe fragen und Antwort speichern
foreach ($groupName in $packages.Keys) {
    $selections[$groupName] = Confirm-Installation -GroupName $groupName
}

# Separat für WSL fragen
$installWSL = Confirm-Installation -GroupName "WSL (Windows Subsystem for Linux)"

Write-Host "`n==========================================" -ForegroundColor Cyan
Write-Host "Konfiguration abgeschlossen!" -ForegroundColor Green
Write-Host "Du kannst den PC jetzt arbeiten lassen. :)" -ForegroundColor Green
Write-Host "==========================================`n" -ForegroundColor Cyan
Start-Sleep -Seconds 3


# --- PHASE 2: INSTALLATION (Hier kannst du weggehen) ---
Write-Host "--- PHASE 2: Installation ---" -ForegroundColor Yellow

foreach ($group in $packages.GetEnumerator()) {
    $groupName = $group.Key
    $appList = $group.Value

    # Prüfen, ob bei der Frage-Phase "Ja" (true) geantwortet wurde
    if ($selections[$groupName]) {
        Write-Host "Starte Installation für: $groupName..." -ForegroundColor Green
        
        foreach ($app in $appList) {
            Write-Host " -> Installiere $app..." -ForegroundColor Cyan
            # Der Parameter "--source winget" verhindert den msstore Zertifikats-Bug!
            winget install --id $app --exact --source winget --silent --accept-package-agreements --accept-source-agreements
        }
        Write-Host "Gruppe '$groupName' abgeschlossen!`n" -ForegroundColor Green
    } else {
        Write-Host "Überspringe $groupName.`n" -ForegroundColor DarkGray
    }
}

# 5. Sonderfall: WSL am Ende installieren
if ($installWSL) {
    Write-Host "------------------------------------------" -ForegroundColor Cyan
    Write-Host "Installiere WSL... (Dies kann einen Moment dauern)" -ForegroundColor Green
    wsl --install --no-distribution
}

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Setup komplett abgeschlossen! Bitte starte deinen PC neu." -ForegroundColor Green