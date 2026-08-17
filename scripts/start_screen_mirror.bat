@echo off
chcp 65001 >nul
setlocal

rem === Параметры (правьте под свою сеть) ===
set ADB=C:\Users\SystemX\AppData\Local\Temp\opencode\platform-tools\adb.exe
set VNC=C:\Program Files\uvnc bvba\UltraVNC\winvnc.exe
set NOVNC=C:\Users\SystemX\AppData\Local\Temp\opencode\noVNC\noVNC-1.7.0
set BOX=192.168.0.132

rem === Автоопределение IP компьютера в сети 192.168.* (или правьте вручную) ===
for /f "delims=" %%i in ('powershell -NoProfile -Command "(Get-NetIPAddress -AddressFamily IPv4 ^| Where-Object {$_.IPAddress -like '192.168.*'} ^| Select-Object -First 1).IPAddress"') do set PCIP=%%i
if "%PCIP%"=="" set PCIP=192.168.0.20

echo === Дублирование экрана ПК на ТВ ===

rem 1. VNC-сервер (порт 5900)
netstat -an | findstr /c:":5900 " >nul 2>&1
if %errorlevel%==0 (
    echo [OK] VNC-сервер уже работает (порт 5900)
) else (
    echo [..] Запуск VNC-сервера...
    start "" "%VNC%"
    timeout /t 3 /nobreak >nul
    echo [OK] VNC-сервер запущен
)

rem 2. noVNC / websockify (порт 6080)
netstat -an | findstr /c:":6080 " >nul 2>&1
if %errorlevel%==0 (
    echo [OK] noVNC уже работает (порт 6080)
) else (
    echo [..] Запуск noVNC (websockify)...
    start "websockify" /min python -m websockify --web=%NOVNC% 6080 127.0.0.1:5900
    timeout /t 3 /nobreak >nul
    echo [OK] noVNC запущен
)

rem 3. Подключение приставки и открытие noVNC в Firefox на ТВ
echo [..] Подключение приставки %BOX%...
"%ADB%" connect %BOX%:5555 >nul 2>&1
"%ADB%" -s %BOX%:5555 shell am force-stop org.mozilla.firefox >nul 2>&1
timeout /t 1 /nobreak >nul
"%ADB%" -s %BOX%:5555 shell am start -a android.intent.action.VIEW -d "http://%PCIP%:6080/vnc.html?host=%PCIP%&port=6080&autoconnect=true&password=tv1234!" -p org.mozilla.firefox >nul 2>&1

echo.
echo === Готово! Экран ПК транслируется на ТВ ===
echo (вкладка: http://%PCIP%:6080/vnc.html)
pause
