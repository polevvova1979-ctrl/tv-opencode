param([string]$Box = "192.168.0.132", [int]$Tail = 800)
$adb = "C:\Users\SystemX\AppData\Local\Temp\opencode\platform-tools\adb.exe"
& $adb -s ${Box}:5555 shell "uiautomator dump /sdcard/ui.xml" 2>&1 | Out-Null
Start-Sleep -Seconds 1
$xml = (& $adb -s ${Box}:5555 shell "cat /sdcard/ui.xml" 2>&1) -join ""
$i = $xml.IndexOf("terminal_view")
if ($i -lt 0) { "NO TERMINAL"; exit }
$seg = $xml.Substring($i, [Math]::Min(500000, $xml.Length - $i))
$m = [regex]::Match($seg, 'content-desc="([^"]*)"')
if (-not $m.Success) { $m = [regex]::Match($seg, "content-desc='([^']*)'") }
if ($m.Success) {
    $d = $m.Groups[1].Value
    $d.Substring([Math]::Max(0, $d.Length - $Tail))
} else { "no content-desc" }
