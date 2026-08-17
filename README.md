# TV OpenCode — opencode и дублирование экрана ПК на ТВ

Вывод **opencode (web-интерфейс)** и **всего экрана Windows** на Android-приставку через локальную сеть.

## Проблема

Приставка TX5 (Android 14) — **32-битная** (`armeabi-v7a`). Сборок opencode для 32-битного ARM нет (только `linux-x64` / `linux-arm64`), поэтому установить opencode **на приставку невозможно**.

**Решение:** opencode работает на ПК в режиме `web`, а на ТВ открывается в браузере приставки по локальной сети — это то же самое окружение opencode, управляемое с телевизора.

## Архитектура

```
┌───────────────────────── ПК (Windows 10, 192.168.0.20) ─────────────────────────┐
│                                                                                  │
│  Ollama (localhost:11434)  ──►  opencode web (0.0.0.0:4096)                     │
│                                       │  http://192.168.0.20:4096               │
│  UltraVNC (winvnc.exe, :5900)  ──►  websockify (0.0.0.0:6080)                   │
│                                                                                  │
└────────────────────────────────────┬─────────────────────────────────────────────┘
                                     │  unicast TCP (Wi-Fi, разные SSID)
┌────────────────────────────────────▼─────────────────────────────────────────────┐
│                     Приставка TX5 (Android 14, 192.168.0.132)                    │
│                                                                                  │
│  Firefox ──► http://192.168.0.20:4096   (opencode web)                           │
│  Firefox ──► http://192.168.0.20:6080/vnc.html  (дублирование экрана)            │
│  Termux ────► node/npm (установлены, но opencode 32-бит не поддерживает)         │
└───────────────────────────────────────────────────────────────────────────────────┘
```

> IP ПК в скриптах определяется автоматически (первый адрес «192.168.*»), так что при смене IP ничего править не нужно.

## Что установлено

### На ПК
| Компонент | Детали |
|---|---|
| UltraVNC 1.8.2.4 | `C:\Program Files\uvnc bvba\UltraVNC\winvnc.exe`, пароль задан через `setpasswd.exe` |
| noVNC 1.7.0 | `...\noVNC\noVNC-1.7.0` (GitHub) |
| websockify 0.13.0 | `python -m websockify --web=<noVNC> 6080 127.0.0.1:5900` |
| opencode 1.18.x | `opencode web --hostname 0.0.0.0 --port 4096` |
| Ollama 0.32.13 | модели: qwen3.5, qwen2.5:7b/1.5b, codellama:7b, llama3.2, mistral:7b, deepseek-coder:6.7b |

Firewall-правила (профиль Private):
- `noVNC 6080` — inbound TCP 6080
- `OpenCode Web 4096` — inbound TCP 4096

### На приставке
- **Firefox** (`org.mozilla.firefox`) — открывает noVNC и opencode web
- **MultiVNC** (`com.coboltforge.dontmind.multivnc`) — резервный VNC-клиент
- **Termux** (`com.termux`, 0.118.3) — node 26.4.0 + npm 11.19.0 установлены (пригодится, если появятся сборки под 32-битный ARM)
- ADB по сети: `adb connect 192.168.0.132:5555`

## Запуск

### Дублирование экрана на ТВ
```bat
scripts\start_screen_mirror.bat
```
Запускает winvnc (если не работает), websockify (если не работает), подключается к приставке по ADB и открывает noVNC в Firefox на ТВ.

### opencode на ТВ
```bat
scripts\start_opencode_web.bat
```
Запускает `opencode web` на 0.0.0.0:4096, затем открывает `http://<автоопределённый IP>:4096` в Firefox на приставке.

## Тонкости, выявленные в процессе

1. **mDNS-изоляция**: ПК и приставка на разных SSID (`RT-WiFi-A986` и `RT-5WiFi-A986`), роутер блокирует multicast между ними → автообнаружение Chromecast/Miracast не работает. Помогает только **unicast TCP**.
2. **Miracast** с ПК невозможен: Wi-Fi-адаптер без WiFi Direct.
3. **TightVNC** не подошёл: в user-mode не отдавал security types, CLI `-setpassword` зависал → заменён на UltraVNC.
4. **RFB-хендшейк**: после баннера `RFB 003.008` обязательно отправить `RFB 003.008\n` обратно, только потом сервер шлёт security types.
5. **Termux без root**: управление только через `adb shell input text` (пробел = `%s`) и чтение экрана через `uiautomator dump`; прямое редактирование `/data/data/com.termux` невозможно.
6. **opencode web**: не забудьте `OPENCODE_SERVER_PASSWORD` для доступа по сети (иначе сервер без защиты).
7. Порт 4096 не блокируется брандмауэром «из коробки» — правило нужно добавлять вручную (как и для 6080).

## Полезные скрипты

| Файл | Назначение |
|---|---|
| `scripts/start_screen_mirror.bat` | Запуск дублирования экрана (VNC+noVNC+Firefox на ТВ) |
| `scripts/start_opencode_web.bat` | Запуск opencode web + открытие на ТВ |
| `scripts/termux_read.ps1` | Чтение последних строк терминала Termux через uiautomator |
| `scripts/termux_ui.ps1` | Быстрый дамп content-desc терминала |
