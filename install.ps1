# ==========================================
# 1. Administrator-Rechte prüfen
# ==========================================
if (!([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Warning "Bitte starte PowerShell als Administrator und führe das Script erneut aus!"
    exit
}

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "  Automatisches Windows Setup-Script      " -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

# ==========================================
# 2. Hilfsfunktion für die Ja/Nein Abfrage
# ==========================================
function Confirm-Installation ($GroupName) {
    while ($true) {
        $response = Read-Host "Möchtest du '$GroupName' installieren? (j/n)"
        if ($response -match "^[jJ]$") { return $true }
        if ($response -match "^[nN]$") { return $false }
    }
}

# ==========================================
# 3. Programm-Gruppen definieren
# ==========================================

# Diese Apps hassen Admin-Rechte und werden ganz am Ende separat behandelt
$userContextApps = @(
    "Spotify.Spotify",
    "Discord.Discord",
    "WhatsApp.WhatsApp"
)

# Das Kern-Setup (Winget IDs)
$packages = [ordered]@{
    "Basis & Browser" = @(
        "7zip.7zip",
        "Mozilla.Firefox",
        "Google.Chrome",
        "Microsoft.Office",
        "Microsoft.Teams"
    )
    "Entwicklung" = @(
        "Docker.DockerDesktop",
        "Neovim.Neovim",
        "Oracle.VirtualBox",
        "PuTTY.PuTTY",
        "MSYS2.MSYS2", # Beinhaltet den GCC Compiler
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

# ==========================================
# --- PHASE 1: KONFIGURATION ---
# ==========================================
Write-Host "--- PHASE 1: Konfiguration ---" -ForegroundColor Yellow
$selections = @{}

# Für jede normale Gruppe fragen
foreach ($groupName in $packages.Keys) {
    $selections[$groupName] = Confirm-Installation -GroupName $groupName
}

# Spezifische Fragen für Sonderfälle
$installWSL = Confirm-Installation -GroupName "WSL (Windows Subsystem for Linux)"
$installUserApps = Confirm-Installation -GroupName "User-Apps (Spotify, Discord, WhatsApp)"

Write-Host "`n==========================================" -ForegroundColor Cyan
Write-Host "Konfiguration abgeschlossen! PC arbeitet jetzt." -ForegroundColor Green
Write-Host "Du kannst dir jetzt einen Kaffee holen. :)" -ForegroundColor Green
Write-Host "==========================================`n" -ForegroundColor Cyan
Start-Sleep -Seconds 3


# ==========================================
# --- PHASE 2: INSTALLATION (Admin) ---
# ==========================================
Write-Host "--- PHASE 2: Installation ---" -ForegroundColor Yellow

foreach ($group in $packages.GetEnumerator()) {
    $groupName = $group.Key
    $appList = $group.Value

    if ($selections[$groupName]) {
        Write-Host "Starte Installation für: $groupName..." -ForegroundColor Green
        
        foreach ($app in $appList) {
            Write-Host " -> Installiere $app..." -ForegroundColor Cyan
            
            # Sonderfall: Battle.net braucht zwingend einen Installationspfad
            if ($app -eq "Blizzard.BattleNet") {
                winget install --id $app --exact --source winget --silent --accept-package-agreements --accept-source-agreements --location "C:\Program Files (x86)\Battle.net"
            } 
            # Standard-Installation für alle anderen
            else {
                winget install --id $app --exact --source winget --silent --accept-package-agreements --accept-source-agreements
            }
        }
        Write-Host "Gruppe '$groupName' abgeschlossen!`n" -ForegroundColor Green
    } else {
        Write-Host "Überspringe $groupName.`n" -ForegroundColor DarkGray
    }
}

# Sonderfall: WSL (muss über Windows-eigenes Tool installiert werden)
if ($installWSL) {
    Write-Host "------------------------------------------" -ForegroundColor Cyan
    Write-Host "Installiere WSL... (Dies kann einen Moment dauern)" -ForegroundColor Green
    wsl --install --no-distribution
}

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Admin-Setup abgeschlossen!" -ForegroundColor Green


# ==========================================
# --- PHASE 3: USER APPS NACHBEREITUNG ---
# ==========================================
if ($installUserApps) {
    Write-Host "`nACHTUNG: Folgende Programme konnten nicht installiert werden, da sie keine Administrator-Rechte moegen:" -ForegroundColor Red
    Write-Host ($userContextApps -join ", ") -ForegroundColor Yellow
    Write-Host "`nBITTE MACHE FOLGENDES NACH DEM NEUSTART:" -ForegroundColor Cyan
    Write-Host "1. Oeffne ein NORMALES PowerShell-Fenster (OHNE Admin-Rechte)."
    Write-Host "2. Kopiere den folgenden Befehl und fuege ihn dort ein:`n"
    
    $userCommand = "winget install --id $($userContextApps -join ' --id ') --exact --source winget --silent --accept-package-agreements --accept-source-agreements"
    Write-Host $userCommand -ForegroundColor Green -BackgroundColor Black
    Write-Host ""
}

Write-Host "Script ist komplett durchgelaufen. Bitte starte deinen PC jetzt neu." -ForegroundColor Green