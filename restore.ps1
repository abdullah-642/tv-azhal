<#
.SYNOPSIS
  يزيل أزهل TV ويعيد التلفزيون كما كان قبل install.ps1.
.EXAMPLE
  .\restore.ps1 -Tv 192.168.1.50
#>
param(
    [string]$Tv,
    # بدون سؤال تأكيد.
    [switch]$Yes
)
. "$PSScriptRoot\tools\common.ps1"
Connect-Tv $Tv
$file = Backup-Path
if (-not (Test-Path $file)) { Stop-With "لا توجد نسخة محفوظة لهذا التلفزيون في $file" }
if (-not $Yes -and (Read-Host 'سيُزال أزهل TV وتعود واجهتك السابقة. اكتب 1 للموافقة') -ne '1') { Stop-With 'أُلغي' }
$data = Get-Content $file -Raw -Encoding UTF8 | ConvertFrom-Json

# الواجهة الأصلية أولاً، حتى لا يبقى التلفزيون بلا شاشة رئيسية.
if ($data.disabled) { Step 'أعيد الواجهة الأصلية'; Tv "pm enable --user 0 $($data.disabled)" | Out-Null }
if ($data.home -match '/' -and $data.home -notmatch 'io\.azhal') { Tv "cmd package set-home-activity --user 0 $($data.home)" | Out-Null }

Step 'أعيد الإعدادات السابقة'
foreach ($s in $data.settings) {
    if ($s.value -eq 'null' -or $s.value -eq '') { Tv "settings delete $($s.table) $($s.key)" | Out-Null }
    else { Tv "settings put $($s.table) $($s.key) '$($s.value)'" | Out-Null }
}
foreach ($p in $Apps.Values) { Step "أحذف $p"; Invoke-Adb -s $script:Address uninstall $p | Out-Null }
Tv 'input keyevent 3' | Out-Null
Remove-Item $file
Done 'رجع التلفزيون كما كان'
Write-Host 'أوقف «تصحيح أخطاء USB» من خيارات المطور في التلفزيون.'
