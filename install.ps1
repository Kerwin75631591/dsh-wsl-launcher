# ============================================================================
# install.ps1 — installer for the "DSH Web" WSL desktop launcher (start + stop).
#
#   * copies the launcher files into %USERPROFILE%\dsh-launcher:
#       dsh-web.sh / start-dsh-web.cmd / stop-dsh-web.sh / stop-dsh-web.cmd / dsh.ico
#   * creates desktop shortcuts:
#       "DSH Web"       — double-click starts dsh web inside WSL and opens the browser
#       "DSH Web Stop"  — double-click fully stops the dsh web backend
#
# Run from Windows (double-click or):
#   powershell -ExecutionPolicy Bypass -File install.ps1
# Idempotent: safe to re-run after updating the files in this folder.
# ============================================================================
$ErrorActionPreference = 'Stop'

$installDir = Join-Path $env:USERPROFILE 'dsh-launcher'
New-Item -ItemType Directory -Force -Path $installDir | Out-Null

foreach ($f in @('dsh-web.sh', 'start-dsh-web.cmd', 'stop-dsh-web.sh', 'stop-dsh-web.cmd', 'dsh.ico')) {
  $src = Join-Path $PSScriptRoot $f
  $dst = Join-Path $installDir $f
  if ((Test-Path $dst) -and ((Get-Item $src).LastWriteTime -le (Get-Item $dst).LastWriteTime)) {
    continue   # already up to date (e.g. running from the install dir itself)
  }
  Copy-Item $src $dst -Force
}

$desktop = [Environment]::GetFolderPath('Desktop')
$ws = New-Object -ComObject WScript.Shell

# Start shortcut
$lnkStart = Join-Path $desktop 'DSH Web.lnk'
$sc = $ws.CreateShortcut($lnkStart)
$sc.TargetPath       = Join-Path $installDir 'start-dsh-web.cmd'
$sc.WorkingDirectory = $installDir
$sc.IconLocation     = (Join-Path $installDir 'dsh.ico') + ',0'
$sc.Description      = 'Start dsh web (DeepSeek Harness) inside WSL and open the web UI'
$sc.Save()

# Stop shortcut
$lnkStop = Join-Path $desktop 'DSH Web Stop.lnk'
$sc2 = $ws.CreateShortcut($lnkStop)
$sc2.TargetPath       = Join-Path $installDir 'stop-dsh-web.cmd'
$sc2.WorkingDirectory = $installDir
$sc2.IconLocation     = (Join-Path $installDir 'dsh.ico') + ',0'
$sc2.Description      = 'Fully stop the dsh web backend running inside WSL'
$sc2.Save()

Write-Host "Installed launcher files -> $installDir"
Write-Host "Desktop shortcuts        -> $lnkStart  /  $lnkStop"
Write-Host "Done. Double-click 'DSH Web' (start) or 'DSH Web Stop' (stop) on the desktop."
