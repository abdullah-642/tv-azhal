# Azhal TV quick setup. Downloads the project into your user folder and starts the installer.
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ProgressPreference = 'SilentlyContinue'
$dir = Join-Path $env:USERPROFILE 'tv-azhal'
$zip = Join-Path $env:TEMP 'tv-azhal.zip'
$new = Join-Path $env:TEMP 'tv-azhal-new'
Write-Host 'Downloading Azhal TV ...'
Invoke-WebRequest 'https://github.com/abdullah-642/tv-azhal/archive/refs/heads/main.zip' -OutFile $zip -UseBasicParsing
if (Test-Path $new) { Remove-Item $new -Recurse -Force }
Expand-Archive $zip $new -Force
New-Item -ItemType Directory -Force $dir | Out-Null
# Copied over the old files, so the saved TV settings in "backup" stay.
Copy-Item "$new\tv-azhal-main\*" $dir -Recurse -Force
Remove-Item $zip; Remove-Item $new -Recurse -Force
powershell -NoProfile -ExecutionPolicy Bypass -File "$dir\install.ps1"
