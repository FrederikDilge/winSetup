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
        $response = Read-Host "Möchtest du die Programme für '$GroupName' installieren? (j/n)"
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
        "Microsoft.Office", # Installiert die Office 365 / Office Suite
        "Microsoft.Teams"
    )
    "Entwicklung" = @(
        "Docker.DockerDesktop",
        "Neovim.Neovim",
        "Oracle.VirtualBox",
        "PuTTY.PuTTY",
        "MSYS2.MSYS2", # Beinhaltet GCC und andere GNU-Tools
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

# 4. Installation der Gruppen
foreach ($group in $packages.GetEnumerator()) {
    $groupName = $group.Key
    $appList = $group.Value

    if (Confirm-Installation -GroupName $groupName) {
        Write-Host "Starte Installation für: $groupName..." -ForegroundColor Green
        
        foreach ($app in $appList) {
            Write-Host " -> Installiere $app..." -ForegroundColor Yellow
            winget install --id $app --exact --silent --accept-package-agreements --accept-source-agreements
        }
        Write-Host "Gruppe '$groupName' abgeschlossen!`n" -ForegroundColor Green
    } else {
        Write-Host "Überspringe $groupName.`n" -ForegroundColor DarkGray
    }
}

# 5. Sonderfall: WSL (Windows Subsystem for Linux)
Write-Host "------------------------------------------" -ForegroundColor Cyan
if (Confirm-Installation -GroupName "WSL (Windows Subsystem for Linux)") {
    Write-Host "Installiere WSL... (Dies kann einen Moment dauern und erfordert einen Neustart)" -ForegroundColor Green
    wsl --install --no-distribution # Installiert WSL. Die Distro (z.B. Ubuntu) kannst du beim ersten Start aus dem Store ziehen.
} else {
    Write-Host "Überspringe WSL.`n" -ForegroundColor DarkGray
}

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Setup abgeschlossen! Bitte starte deinen PC neu." -ForegroundColor Green