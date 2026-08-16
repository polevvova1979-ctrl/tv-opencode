param([string]$Box = "192.168.0.132")
$adb = "C:\Users\SystemX\AppData\Local\Temp\opencode\platform-tools\adb.exe"
& $adb -s ${Box}:5555 shell "uiautomator dump /sdcard/ui.xml" 2>&1 | Out-Null
Start-Sleep -Seconds 1
$xml = & $adb -s ${Box}:5555 shell "cat /sdcard/ui.xml" 2>&1
$m = [regex]::Match(($xml -join ""), 'content-desc="([^"]*)"')
if ($m.Success) {
    $desc = $m.Groups[1].Value
    "ТЕРМИНАЛ: " + $desc.Substring(0, [Math]::Min($desc.Length, 1200))
} else {
    "Нет content-desc"
}
