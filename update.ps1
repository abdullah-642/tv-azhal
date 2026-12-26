<#
.SYNOPSIS
  يحدّث أزهل TV إلى أحدث إصدار. إعداداتك وتطبيقاتك المفضلة تبقى كما هي.
.EXAMPLE
  .\update.ps1 -Tv 192.168.1.50
#>
param(
    [string]$Tv,
    # يثبّت من مجلد apk بجانب السكربت بدل التحميل.
    [switch]$Local
)
. "$PSScriptRoot\tools\common.ps1"
Connect-Tv $Tv
if ((Tv 'pm list packages io.azhal.tv') -notmatch 'io\.azhal\.tv') { Stop-With 'أزهل TV غير مثبّت على هذا التلفزيون. استخدم install.ps1' }
function Version { if ((Tv 'dumpsys package io.azhal.tv') -match 'versionName=(\S+)') { $Matches[1] } }
$before = Version
Install-Apks (Get-Apks -Latest:(-not $Local))
Tv 'input keyevent 3' | Out-Null
Done "الإصدار: $before ← $(Version)"
