# ==========================================
# Automatisches Windows Setup-Script
# Laeuft komplett ohne Rueckfragen durch. Als Administrator starten:
#   Set-ExecutionPolicy Bypass -Scope Process -Force; .\install.ps1
#
# Optionen:
#   -OhneUserApps       Spotify, Discord usw. nicht automatisch installieren
#   -OhneNichtStille    install-interaktiv.ps1 am Ende NICHT starten
# ==========================================
param(
    [switch] $OhneUserApps,
    [switch] $OhneNichtStille
)

. "$PSScriptRoot\common.ps1"

if (-not (Test-Admin)) {
    Write-Warning "Bitte starte PowerShell als Administrator und fuehre das Script erneut aus!"
    exit 1
}

# Node.js: $true = nvm-windows (mehrere Node-Versionen, danach 'nvm install lts'),
#          $false = festes Node.js (aktuelle Version). Beides gleichzeitig vertraegt sich nicht.
$NodeUeberNvm = $false

$LogOrdner = Join-Path $PSScriptRoot 'logs'
New-Item -ItemType Directory -Force $LogOrdner | Out-Null
$Stempel = Get-Date -Format 'yyyy-MM-dd_HH-mm'
Start-Transcript -Path (Join-Path $LogOrdner "install_$Stempel.log") | Out-Null

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "  Automatisches Windows Setup-Script      " -ForegroundColor Cyan
Write-Host "  Keine Eingaben noetig - Zeit fuer Kaffee :)" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan

Initialize-Winget

# ==========================================
# Programm-Gruppen (winget IDs)
# ==========================================
$packages = [ordered]@{
    "Basis & Browser" = @(
        "Microsoft.VCRedist.2015+.x64",   # wird u.a. von VirtualBox und Afterburner gebraucht
        "7zip.7zip",
        "Mozilla.Firefox",
        "Google.Chrome",
        "Microsoft.Office",
        "Microsoft.Teams",
        "KeePassXCTeam.KeePassXC",
        "Notepad++.Notepad++",
        "VideoLAN.VLC"
    )
    "Entwicklung" = @(
        "Git.Git",
        "GitHub.cli",
        "Neovim.Neovim",
        "PuTTY.PuTTY",
        "MSYS2.MSYS2", # Beinhaltet den GCC Compiler
        @{ Id = "Python.Python.3.12"; Args = @('--override', '/quiet InstallAllUsers=1 PrependPath=1 Include_launcher=1') },
        $(if ($NodeUeberNvm) { "AuthorSoftware.NVMWindows" } else { "OpenJS.NodeJS" }),
        "Rustlang.Rustup",
        "Kitware.CMake",
        "Microsoft.VisualStudio.2022.Community",   # nur Core-Editor, Workloads spaeter im VS Installer
        "Microsoft.VisualStudioCode",
        "Postman.Postman",
        "ArduinoSA.IDE.stable",
        "Docker.DockerDesktop",                    # braucht WSL (wird vorher aktiviert)
        "Tailscale.Tailscale",                     # Vaultwarden per 'tailscale serve' im Tailnet
        "WiresharkFoundation.Wireshark",
        "Gyan.FFmpeg"
    )
    "Gaming & Kommunikation" = @(
        "Valve.Steam",
        "EpicGames.EpicGamesLauncher",
        "Ubisoft.Connect",
        "TeamSpeakSystems.TeamSpeakClient",
        "Mojang.MinecraftLauncher",
        "Overwolf.CurseForge",
        "LabyMediaGmbH.LabyModLauncher"
    )
    "System-Tools & Hardware" = @(
        "CrystalDewWorld.CrystalDiskInfo",
        "Elgato.4KCaptureUtility",
        "Guru3D.Afterburner",
        "Guru3D.RTSS",          # bringt Afterburner meist mit - dann wird es hier uebersprungen
        "MSI.Kombustor.4",
        "Insecure.Nmap",
        "JAMSoftware.TreeSize.Free",
        "RaspberryPiFoundation.RaspberryPiImager"
    )
}

$wslDistros = @(
    "Canonical.Ubuntu",
    "OffSec.KaliLinux"
)

# ==========================================
# PHASE 1: WSL (vor Docker!)
# ==========================================
Write-Host "`n=== WSL ===" -ForegroundColor Green
wsl --install --no-distribution
$script:Ergebnisse.Add([pscustomobject]@{ Paket = 'WSL'; Ok = ($LASTEXITCODE -in 0, 3010); Status = "Exit $LASTEXITCODE, Neustart noetig" })

# ==========================================
# PHASE 2: Programme (Admin, still)
# ==========================================
Install-Gruppen $packages

Write-Host "`n=== WSL-Distributionen ===" -ForegroundColor Green
foreach ($d in $wslDistros) { Install-App $d }

# ==========================================
# PHASE 3: User-Apps (laufen als normaler Benutzer, ohne Admin)
# ==========================================
if (-not $OhneUserApps) {
    Write-Host "`n=== User-Apps (als normaler Benutzer) ===" -ForegroundColor Green
    $benutzer = (Get-CimInstance Win32_ComputerSystem).UserName   # der angemeldete Benutzer, nicht der Admin
    $fertig   = Join-Path $LogOrdner "user-apps_$Stempel.done"
    $userLog  = Join-Path $LogOrdner "user-apps_$Stempel.log"
    $taskName = 'winSetup-UserApps'

    $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument (
        "-NoProfile -ExecutionPolicy Bypass -File `"$PSScriptRoot\install-user.ps1`" -LogDatei `"$userLog`" -FertigDatei `"$fertig`"")
    $principal = New-ScheduledTaskPrincipal -UserId $benutzer -LogonType Interactive -RunLevel Limited
    Register-ScheduledTask -TaskName $taskName -Action $action -Principal $principal -Force | Out-Null
    Start-ScheduledTask -TaskName $taskName

    Write-Host "Laeuft in eigenem Fenster als $benutzer, warte auf Abschluss (max. 60 min)..."
    $bis = (Get-Date).AddMinutes(60)
    while (-not (Test-Path $fertig) -and (Get-Date) -lt $bis) { Start-Sleep -Seconds 10 }
    Unregister-ScheduledTask -TaskName $taskName -Confirm:$false

    if (Test-Path $fertig) {
        Get-Content $fertig | ForEach-Object {
            $p = $_ -split "`t"
            $script:Ergebnisse.Add([pscustomobject]@{ Paket = $p[0]; Ok = [bool]::Parse($p[1]); Status = "$($p[2]) (User)" })
        }
    } else {
        Write-Warning "User-Apps nicht fertig geworden. Manuell nachholen: install-user.ps1 in NORMALER PowerShell starten."
        $script:Ergebnisse.Add([pscustomobject]@{ Paket = 'install-user.ps1'; Ok = $false; Status = 'Timeout / nicht gelaufen' })
    }
}

# ==========================================
# PHASE 4: Nicht ganz stille Installer (koennen Fenster zeigen)
# ==========================================
if (-not $OhneNichtStille) {
    . "$PSScriptRoot\install-interaktiv.ps1" -AlsTeil
}

Show-Zusammenfassung

Write-Host "`nManuell installieren (nicht per winget verfuegbar):" -ForegroundColor Yellow
Write-Host "  siehe README.md -> 'Manuelle Programme'"
if ($NodeUeberNvm) { Write-Host "`nNach dem Neustart: 'nvm install lts' und 'nvm use lts'" -ForegroundColor Yellow }

Stop-Transcript | Out-Null
Write-Host "`nScript ist komplett durchgelaufen. Bitte starte deinen PC jetzt neu." -ForegroundColor Green
