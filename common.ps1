# ==========================================
# Gemeinsame Hilfsfunktionen fuer install*.ps1
# Wird per Dot-Sourcing geladen: . "$PSScriptRoot\common.ps1"
# ==========================================

if (-not $script:Ergebnisse) {   # nicht zuruecksetzen, wenn ein Script das andere einbindet
    $script:Ergebnisse = [System.Collections.Generic.List[object]]::new()
}

# winget-Rueckgabecodes, die KEIN Fehler sind
$script:WingetOk = @{
    0           = 'installiert'
    -1978335189 = 'bereits aktuell'                  # 0x8A15002B UPDATE_NOT_APPLICABLE
    -1978335135 = 'bereits installiert'              # 0x8A150061 PACKAGE_ALREADY_INSTALLED
    -1978334967 = 'installiert, Neustart noetig'     # 0x8A150109 REBOOT_REQUIRED_TO_FINISH
    -1978334966 = 'Neustart noetig, danach erneut'   # 0x8A15010A REBOOT_REQUIRED_FOR_INSTALL
    3010        = 'installiert, Neustart noetig'     # MSI ERROR_SUCCESS_REBOOT_REQUIRED
    1641        = 'installiert, Neustart eingeleitet'
}

function Test-Admin {
    ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Auf frischem Windows 11 ist winget manchmal erst nach dem ersten Store-Update da.
function Initialize-Winget {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Host "winget nicht gefunden - registriere App Installer..." -ForegroundColor Yellow
        try {
            Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe -ErrorAction Stop
        } catch {
            Write-Warning "App Installer konnte nicht registriert werden: $($_.Exception.Message)"
        }
        # PATH der aktuellen Sitzung um WindowsApps ergaenzen
        $env:Path += ";$env:LOCALAPPDATA\Microsoft\WindowsApps"
    }
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw "winget ist nicht verfuegbar. Bitte 'App Installer' im Microsoft Store aktualisieren und das Script erneut starten."
    }
    winget source update --disable-interactivity | Out-Null
}

# Installiert ein Paket still. Eintrag ist entweder eine ID (string) oder ein Hashtable:
#   @{ Id = '...'; Source = 'msstore'; Args = @('--override', '...') }
function Install-App {
    param([Parameter(Mandatory)] $Eintrag)

    if ($Eintrag -is [string]) { $Eintrag = @{ Id = $Eintrag } }
    $id     = $Eintrag.Id
    $source = if ($Eintrag.Source) { $Eintrag.Source } else { 'winget' }
    $extra  = if ($Eintrag.Args)   { @($Eintrag.Args) } else { @() }

    Write-Host " -> $id" -ForegroundColor Cyan
    $wingetArgs = @('install', '--id', $id, '--exact', '--source', $source,
                    '--silent', '--disable-interactivity',
                    '--accept-package-agreements', '--accept-source-agreements') + $extra
    & winget @wingetArgs
    $code = $LASTEXITCODE

    $ok = $script:WingetOk.ContainsKey($code)
    $text = if ($ok) { $script:WingetOk[$code] } else { 'FEHLER {0} (0x{1:X8})' -f $code, $code }
    $script:Ergebnisse.Add([pscustomobject]@{ Paket = $id; Ok = $ok; Status = $text })
    if (-not $ok) { Write-Host "    $text" -ForegroundColor Red }
}

function Install-Gruppen {
    param([Parameter(Mandatory)] [System.Collections.Specialized.OrderedDictionary] $Gruppen)
    foreach ($g in $Gruppen.GetEnumerator()) {
        Write-Host "`n=== $($g.Key) ===" -ForegroundColor Green
        foreach ($e in $g.Value) { Install-App $e }
    }
}

function Show-Zusammenfassung {
    param([string] $Titel = 'Zusammenfassung')
    Write-Host "`n==========================================" -ForegroundColor Cyan
    Write-Host "  $Titel" -ForegroundColor Cyan
    Write-Host "==========================================" -ForegroundColor Cyan
    $fehler = @($script:Ergebnisse | Where-Object { -not $_.Ok })
    $neustart = @($script:Ergebnisse | Where-Object { $_.Status -like '*Neustart*' })
    Write-Host ("{0} Pakete ok, {1} Fehler" -f ($script:Ergebnisse.Count - $fehler.Count), $fehler.Count)
    if ($neustart) { Write-Host "Neustart noetig fuer: $(($neustart.Paket) -join ', ')" -ForegroundColor Yellow }
    if ($fehler) {
        Write-Host "`nFehlgeschlagen (einfach Script erneut starten, Installiertes wird uebersprungen):" -ForegroundColor Red
        $fehler | Format-Table Paket, Status -AutoSize | Out-String | Write-Host
    }
}
