# دوال مشتركة بين install.ps1 و update.ps1 و restore.ps1
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Root = Split-Path $PSScriptRoot -Parent
$Source = 'https://raw.githubusercontent.com/abdullah-642/tv-azhal/main/apk'
$Apps = [ordered]@{ 'azhal-tv.apk' = 'io.azhal.tv'; 'azhal-lab.apk' = 'io.azhal.lab'; 'azhal-shield.apk' = 'io.azhal.shield' }
$Button = 'io.azhal.tv/io.azhal.tv.ButtonService'

function Step([string]$Text) { Write-Host "• $Text" -ForegroundColor Cyan }
function Done([string]$Text) { Write-Host "✓ $Text" -ForegroundColor Green }
function Stop-With([string]$Text) { Write-Host "✗ $Text" -ForegroundColor Red; exit 1 }

# adb يكتب رسائل عادية على مخرج الأخطاء، فلا نعدّها فشلاً.
function Invoke-Adb { $ErrorActionPreference = 'Continue'; (& $script:AdbPath @args 2>&1 | ForEach-Object { "$_" }) -join "`n" }
function Tv([string]$Command) { (Invoke-Adb -s $script:Address shell $Command).Trim() }

function Find-Adb {
    $found = Get-Command adb -CommandType Application -ErrorAction SilentlyContinue
    if ($found) { return @($found)[0].Source }
    foreach ($p in "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe", "$Root\.tools\platform-tools\adb.exe") { if (Test-Path $p) { return $p } }
    Step 'أحمّل أداة adb الرسمية من Google'
    New-Item -ItemType Directory -Force "$Root\.tools" | Out-Null
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest 'https://dl.google.com/android/repository/platform-tools-latest-windows.zip' -OutFile "$Root\.tools\adb.zip" -UseBasicParsing
    Expand-Archive "$Root\.tools\adb.zip" "$Root\.tools" -Force
    Remove-Item "$Root\.tools\adb.zip"
    "$Root\.tools\platform-tools\adb.exe"
}

function Connect-Tv([string]$Address) {
    $script:AdbPath = Find-Adb
    if (-not $Address) {
        $ready = @((Invoke-Adb devices) -split "`n" | Where-Object { $_ -match "\tdevice$" } | ForEach-Object { ($_ -split "`t")[0] })
        if ($ready.Count -eq 1) { $Address = $ready[0] }
        elseif ($ready.Count -gt 1) { Stop-With "أكثر من جهاز متصل: $($ready -join '، '). حدّد التلفزيون: -Tv العنوان" }
        elseif (-not [Console]::IsInputRedirected) { $Address = (Read-Host 'اكتب عنوان التلفزيون، مثل 192.168.1.50. تجده في التلفزيون: الإعدادات ثم الشبكة').Trim() }
        if (-not $Address) { Stop-With 'اكتب عنوان التلفزيون، مثل: -Tv 192.168.1.50. تجده في التلفزيون: الإعدادات ثم الشبكة' }
    }
    if ($Address -match '^\d+(\.\d+){3}$') { $Address += ':5555' }
    $script:Address = $Address
    Step "أتصل بالتلفزيون $Address"
    if ($Address -match ':\d+$') { Invoke-Adb connect $Address | Out-Null }
    for ($i = 0; $i -lt 60; $i++) {
        $state = Invoke-Adb -s $Address get-state
        if ($state -eq 'device') { break }
        if ($state -match 'unauthorized' -and $i -eq 0) { Write-Host '  وافق على رسالة «السماح بتصحيح الأخطاء» في شاشة التلفزيون، واختر «السماح دائماً»' -ForegroundColor Yellow }
        elseif ($state -notmatch 'unauthorized|authorizing' -and $i -ge 5) { Stop-With 'لم أصل إلى التلفزيون. تأكد أنه شغّال وعلى نفس الشبكة، وأن «تصحيح أخطاء USB» مفعّل في خيارات المطور' }
        Start-Sleep 2
        if ($Address -match ':\d+$' -and $state -notmatch 'unauthorized') { Invoke-Adb connect $Address | Out-Null }
    }
    if ($state -ne 'device') { Stop-With 'لم تصل الموافقة من التلفزيون. شغّل الأمر مرة ثانية ووافق على الرسالة' }
    if ([int](Tv 'getprop ro.build.version.sdk') -lt 29) { Stop-With 'يحتاج أندرويد 10 أو أحدث' }
    if ((Tv 'pm list features') -notmatch 'android.software.leanback') { Stop-With 'هذا الجهاز ليس Android TV أو Google TV' }
    Done "$(Tv 'getprop ro.product.manufacturer') $(Tv 'getprop ro.product.model')، API $(Tv 'getprop ro.build.version.sdk')"
}

# الملفات من مجلد apk، أو أحدثها من المستودع. لا يُثبَّت ملف لا تطابق بصمته القائمة.
function Get-Apks([switch]$Latest) {
    $dir = "$Root\apk"
    if ($Latest -or -not (Test-Path "$dir\SHA256SUMS")) {
        Step 'أحمّل أحدث إصدار'
        $dir = "$Root\.tools\apk"; New-Item -ItemType Directory -Force $dir | Out-Null
        $ProgressPreference = 'SilentlyContinue'
        foreach ($f in @('SHA256SUMS') + $Apps.Keys) { Invoke-WebRequest "$Source/$f" -OutFile "$dir\$f" -UseBasicParsing }
    }
    $sums = @{}; Get-Content "$dir\SHA256SUMS" | ForEach-Object { $h, $n = $_ -split '\s+\*?', 2; $sums[$n] = $h }
    foreach ($f in $Apps.Keys) { if ((Get-FileHash "$dir\$f" -Algorithm SHA256).Hash -ne $sums[$f]) { Stop-With "الملف $f غير سليم. حمّل المشروع مرة ثانية" } }
    $dir
}

function Install-Apks([string]$Dir) {
    foreach ($f in $Apps.Keys) {
        Step "أثبّت $f"
        $out = Invoke-Adb -s $script:Address install -r "$Dir\$f"
        if ($out -notmatch 'Success') { Stop-With "لم يثبت $f`n$out" }
    }
    Step 'أجهّز الواجهة لتفتح بسرعة. يأخذ دقيقة تقريباً'
    Tv 'cmd package compile -m speed -f io.azhal.tv' | Out-Null
}

# باسم الجهاز لا بعنوانه، لأن الراوتر قد يغيّر العنوان.
function Backup-Path { "$Root\backup\$(Tv 'settings get secure android_id').json" }
function Test-Home { Tv 'input keyevent 3' | Out-Null; Start-Sleep 3; (Tv 'dumpsys activity activities | grep mResumed') -match 'io\.azhal\.tv/' }
