@echo off
chcp 65001 >nul
setlocal

rem === Параметры (правьте под свою сеть) ===
set ADB=C:\Users\SystemX\AppData\Local\Temp\opencode\platform-tools\adb.exe
set OPENCODE=C:\Users\SystemX\.opencode\bin\opencode.exe
set BOX=192.168.0.132
set PORT=4096

rem === Автоопределение IP компьютера в сети 192.168.* (или правьте вручную) ===
for /f "delims=" %%i in ('powershell -NoProfile -Command "(Get-NetIPAddress -AddressFamily IPv4 ^| Where-Object {$_.IPAddress -like '192.168.*'} ^| Select-Object -First 1).IPAddress"') do set PCIP=%%i
if "%PCIP%"=="" set PCIP=192.168.0.20

echo === opencode web для доступа с ТВ ===

rem 1. Сервер opencode web (порт 4096)
netstat -an | findstr /c:":%PORT% " >nul 2>&1
if %errorlevel%==0 (
    echo [OK] opencode web уже работает (порт %PORT%)
) else (
    echo [..] Запуск opencode web на 0.0.0.0:%PORT%...
    start "opencode web" /min "%OPENCODE%" web --hostname 0.0.0.0 --port %PORT%
    timeout /t 5 /nobreak >nul
    echo [OK] opencode web запущен
)

rem 2. Открытие веб-интерфейса в Firefox на ТВ
echo [..] Открытие http://%PCIP%:%PORT%/ на приставке %BOX%...
"%ADB%" connect %BOX%:5555 >nul 2>&1
"%ADB%" -s %BOX%:5555 shell am force-stop org.mozilla.firefox >nul 2>&1
timeout /t 1 /nobreak >nul
"%ADB%" -s %BOX%:5555 shell am start -a android.intent.action.VIEW -d "http://%PCIP%:%PORT%/" -p org.mozilla.firefox >nul 2>&1

echo.
echo === Готово! opencode доступен с ТВ ===
echo (вкладка: http://%PCIP%:%PORT%/  |  пароль через OPENCODE_SERVER_PASSWORD если задан)
pause
