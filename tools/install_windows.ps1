# Installs Echo for the current user: a release build in
# %LOCALAPPDATA%\Programs\Echo, an "Echo" entry in the Start menu, and an
# entry in Settings > Apps to remove it. Run it again after pulling changes
# to update the installed copy. Lessons and settings are not touched: they
# live in %APPDATA%\dev.echo\echo, shared with development builds.
#
#   powershell -ExecutionPolicy Bypass -File tools\install_windows.ps1 [-NoBuild]
#
# The speech worker is not bundled yet, so the shortcut starts Echo in this
# checkout, where it finds workers\echo_worker\.venv. If the checkout moves,
# run this script again from the new place.
param([switch]$NoBuild)
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent $PSScriptRoot
$app = Join-Path $repo 'apps\echo'
$built = Join-Path $app 'build\windows\x64\runner\Release'
$dest = Join-Path $env:LOCALAPPDATA 'Programs\Echo'
$exe = Join-Path $dest 'echo.exe'
$startMenu = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
$link = Join-Path $startMenu 'Echo.lnk'
$uninstallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Echo'

if (-not $NoBuild) {
  Push-Location $app
  try {
    flutter build windows --release
    if ($LASTEXITCODE -ne 0) { throw "flutter build failed ($LASTEXITCODE)" }
  } finally { Pop-Location }
}
if (-not (Test-Path (Join-Path $built 'echo.exe'))) { throw "No release build at $built" }

# The installed copy can't be replaced while it runs.
Get-Process echo -ErrorAction SilentlyContinue |
  Where-Object { $_.Path -and $_.Path -ieq $exe } |
  ForEach-Object { $_.CloseMainWindow() | Out-Null; if (-not $_.WaitForExit(5000)) { $_.Kill() } }

New-Item -ItemType Directory -Force $dest | Out-Null
robocopy $built $dest /MIR /NFL /NDL /NJH /NJS /NP /XF uninstall.ps1 | Out-Null
if ($LASTEXITCODE -ge 8) { throw "Copying the build failed (robocopy $LASTEXITCODE)" }

$worker = Join-Path $repo 'workers\echo_worker\.venv\Scripts\python.exe'
if (-not (Test-Path $worker)) {
  Write-Warning "No speech worker at $worker. Echo opens, but making new lessons needs it (see README)."
}

$shell = New-Object -ComObject WScript.Shell
$s = $shell.CreateShortcut($link)
$s.TargetPath = $exe
$s.WorkingDirectory = $repo
$s.IconLocation = "$exe,0"
$s.Description = 'Echo: American English pronunciation and intonation practice'
$s.Save()

$uninstall = Join-Path $dest 'uninstall.ps1'
@"
`$ErrorActionPreference = 'SilentlyContinue'
Get-Process echo | Where-Object { `$_.Path -ieq '$exe' } | Stop-Process -Force
Remove-Item -LiteralPath '$link' -Force
Remove-Item -LiteralPath '$uninstallKey' -Recurse -Force
Set-Location `$env:TEMP
Remove-Item -LiteralPath '$dest' -Recurse -Force
"@ | Set-Content -Encoding UTF8 $uninstall

New-Item -Force $uninstallKey | Out-Null
$version = (Select-String -Path (Join-Path $app 'pubspec.yaml') -Pattern '^version:\s*([^+\s]+)').Matches[0].Groups[1].Value
$size = [int]((Get-ChildItem $dest -Recurse -File | Measure-Object Length -Sum).Sum / 1KB)
$values = @{
  DisplayName = 'Echo'; DisplayVersion = $version; Publisher = 'Echo'
  DisplayIcon = "$exe,0"; InstallLocation = $dest
  UninstallString = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$uninstall`""
}
foreach ($k in $values.Keys) { Set-ItemProperty $uninstallKey -Name $k -Value $values[$k] }
Set-ItemProperty $uninstallKey -Name EstimatedSize -Value $size -Type DWord
Set-ItemProperty $uninstallKey -Name NoModify -Value 1 -Type DWord
Set-ItemProperty $uninstallKey -Name NoRepair -Value 1 -Type DWord

Write-Output "Installed Echo $version in $dest"
Write-Output "Start menu: $link"
