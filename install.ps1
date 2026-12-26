<#
.SYNOPSIS
  يثبّت أزهل TV على تلفزيون Android TV أو Google TV عبر الشبكة، ويحفظ الإعدادات السابقة ليعيدها restore.ps1.
.EXAMPLE
  .\install.ps1 -Tv 192.168.1.50
.EXAMPLE
  .\install.ps1 -Tv 192.168.1.50 -DisableOldHome
#>
param(
    # عنوان التلفزيون على الشبكة. يُستغنى عنه إذا كان متصلاً بـ adb من قبل.
    [string]$Tv,
    # يعطّل الواجهة الأصلية إذا بقيت تظهر مع زر الرئيسية. يعيدها restore.ps1.
    [switch]$DisableOldHome
)
. "$PSScriptRoot\tools\common.ps1"
Connect-Tv $Tv

$file = Backup-Path
$keys = @(
    @('secure', 'screensaver_components'), @('secure', 'screensaver_enabled'), @('secure', 'enabled_accessibility_services'),
    @('secure', 'accessibility_enabled'), @('system', 'screen_off_timeout')
)
$home1 = (Tv 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME') -split "`n" | Select-Object -Last 1
if (-not (Test-Path $file)) {
    Step 'أحفظ إعدادات التلفزيون الحالية'
    New-Item -ItemType Directory -Force (Split-Path $file) | Out-Null
    $settings = foreach ($k in $keys) { [ordered]@{ table = $k[0]; key = $k[1]; value = (Tv "settings get $($k[0]) $($k[1])") } }
    [ordered]@{ home = $home1.Trim(); disabled = ''; settings = @($settings) } | ConvertTo-Json -Depth 4 | Set-Content $file -Encoding UTF8
    Done "النسخة في $file"
}

$mine = @((Tv 'pm list packages -3') -split "`n" | Where-Object { $_ -and $_ -notmatch 'io\.azhal\.' })
Install-Apks (Get-Apks)

Step 'أعطي كل تطبيق ما يحتاجه فقط'
$grants = @(
    'appops set io.azhal.tv SYSTEM_ALERT_WINDOW allow',                      # تنبيه الأذان فوق التطبيقات
    'appops set io.azhal.tv WRITE_SETTINGS allow',                           # مدة شاشة السكون من الإعدادات
    'pm grant io.azhal.lab android.permission.WRITE_SECURE_SETTINGS',        # تغيير DNS بعد موافقتك
    'appops set io.azhal.lab GET_USAGE_STATS allow',                         # استهلاك التطبيقات للإنترنت
    'appops set io.azhal.shield GET_USAGE_STATS allow',                      # الرفع غير المعتاد
    'pm grant io.azhal.shield android.permission.READ_EXTERNAL_STORAGE'      # فحص مجلد التنزيلات
)
foreach ($g in $grants) { $r = Tv $g; if ($r -match 'Exception|Error|not ') { Write-Host "  لم يُقبل: $g" -ForegroundColor Yellow } }

$services = Tv 'settings get secure enabled_accessibility_services'
if ($services -notmatch [regex]::Escape($Button)) {
    $all = if ($services -and $services -ne 'null') { "${services}:$Button" } else { $Button }
    Tv "settings put secure enabled_accessibility_services '$all'" | Out-Null
}
Tv 'settings put secure accessibility_enabled 1' | Out-Null
Tv 'settings put secure screensaver_components io.azhal.tv/io.azhal.tv.sleep.SleepDreamService' | Out-Null
Tv 'settings put secure screensaver_enabled 1' | Out-Null
Tv 'settings put system screen_off_timeout 300000' | Out-Null

Step 'أجعل أزهل TV الشاشة الرئيسية'
Tv 'cmd package set-home-activity --user 0 io.azhal.tv/.MainActivity' | Out-Null
$works = Test-Home
if (-not $works -and -not $DisableOldHome -and -not [Console]::IsInputRedirected) {
    Write-Host 'زر الرئيسية ما زال يفتح الواجهة القديمة. أعطّلها ليفتح أزهل TV؟ لا يُحذف شيء، وتعيدها restore.ps1 متى شئت.' -ForegroundColor Yellow
    $DisableOldHome = (Read-Host 'اكتب 1 للموافقة، أو اضغط Enter لتركها') -eq '1'
}
if (-not $works -and $DisableOldHome) {
    # لا تُعطَّل واجهة إلا بعد التأكد أن واجهتنا تعمل.
    Tv 'am start -W -n io.azhal.tv/.MainActivity' | Out-Null
    if ((Tv 'dumpsys activity activities | grep mResumed') -notmatch 'io\.azhal\.tv/') { Stop-With 'لم تفتح واجهة أزهل، فلم أعطّل الواجهة الأصلية' }
    $data = Get-Content $file -Raw -Encoding UTF8 | ConvertFrom-Json
    $old = ($data.home -split '/')[0]
    if ($old -and $old -notmatch 'io\.azhal|^android$') {
        $data.disabled = $old; $data | ConvertTo-Json -Depth 4 | Set-Content $file -Encoding UTF8
        Tv "pm disable-user --user 0 $old" | Out-Null
        $works = Test-Home
        if (-not $works) { Tv "pm enable --user 0 $old" | Out-Null }
    }
}
if ($works) { Done 'زر الرئيسية يفتح أزهل TV' }
else {
    Write-Host '! التلفزيون ما زال يفتح واجهته الأصلية مع زر الرئيسية.' -ForegroundColor Yellow
    Write-Host '  أزهل TV يعمل كتطبيق. لجعله الواجهة الوحيدة أعد الأمر مع -DisableOldHome'
}
Tv 'am start -n io.azhal.tv/.MainActivity' | Out-Null

$kept = @((Tv 'pm list packages -3') -split "`n" | Where-Object { $_ -in $mine })
if ($mine) { Done "تطبيقاتك كما هي بحساباتها: $($kept.Count) من $($mine.Count)" }
Done 'اكتمل التثبيت'
Write-Host '  تجد تطبيقاتك في الشريط السفلي، وترتّبها من: الإعدادات ثم الشريط السفلي'
Write-Host ''
Write-Host 'الخطوة الأخيرة: جرّب زر الرئيسية من الريموت، ثم أوقف «تصحيح أخطاء USB» من خيارات المطور في التلفزيون.'
Write-Host 'منفذ التصحيح المفتوح على الشبكة يعرّض التلفزيون للاختراق. فعّله فقط وقت التحديث أو الرجوع للأصل.'
