# winSetup

Setzt einen frischen Windows-PC per `winget` auf, **ohne Rückfragen**.

## Benutzung

PowerShell **als Administrator** im Repo-Ordner:

```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force; .\install.ps1
```

Danach neu starten. Wenn ein Paket fehlschlägt, das Skript einfach erneut starten. Was schon installiert ist, wird übersprungen.
Logs liegen in `logs\`.

| Skript | Rechte | Inhalt |
|---|---|---|
| `install.ps1` | Admin | WSL, alle stillen Programme, WSL-Distros. Startet am Ende die beiden anderen Skripte. |
| `install-user.ps1` | **normaler User** | Spotify, Discord, WhatsApp (Store), Claude, Ollama. `install.ps1` startet es automatisch über eine geplante Aufgabe als angemeldeter Benutzer. |
| `install-interaktiv.ps1` | Admin | Installer, die evtl. ein Fenster zeigen: Battle.net, Rockstar, League of Legends/Riot, VirtualBox, Google Play Spiele |
| `common.ps1` | – | Gemeinsame Funktionen (winget-Aufruf, Fehlerauswertung, Zusammenfassung) |

Optionen: `.\install.ps1 -OhneUserApps -OhneNichtStille`

**Node.js:** Oben in `install.ps1` stellt `$NodeUeberNvm = $true` auf nvm-windows statt eines festen Node.js um.

**Visual Studio** wird bewusst ohne Workloads installiert. Die Workloads wählst du danach im VS Installer.

**WSL-Distros** (Ubuntu, Kali): Benutzername und Passwort fragen sie beim ersten Start ab.

## Manuelle Programme (nicht per winget verfügbar)

| Programm | Woher |
|---|---|
| NVIDIA App (Treiber) | https://www.nvidia.com/de-de/software/nvidia-app/ |
| Npcap (für Wireshark/Nmap-Capture, nicht still installierbar) | https://npcap.com/#download |
| Voicemod | https://www.voicemod.net/ |
| Cheat Engine | https://www.cheatengine.org/ (beim Installer Zusatz-Angebote abwählen!) |
| Cisco Packet Tracer | https://www.netacad.com/ (Login nötig) |
| Escape from Tarkov Launcher | https://www.escapefromtarkov.com/ (Login nötig) |
| Wallpaper Engine | über Steam |
| LG Monitor-Software (OnScreen Control) | LG-Supportseite des Monitors |
| Realtek Audio | kommt meist über Windows Update, sonst Mainboard-Herstellerseite |
