# GTA Vice City Nextgen Edition на Linux (Steam / Proton)

Готовый набор конфигов, твиков производительности, `IVTweaker` + нативный пост-процессинг `vkBasalt` (вместо тяжёлого Windows ENB), а также инструкция по запуску **GTA Vice City Nextgen Edition** (`public 1.2`, на движке GTA IV 1.0.7.0 / RAGE) на Linux.

---

## Проверенное окружение

- **ОС:** Arch Linux (Wayland / Hyprland)
- **CPU / GPU:** AMD Ryzen 7 5700X / NVIDIA GeForce RTX 3080
- **Монитор:** 4K (3840×2160), 60 Гц, VRR (G-Sync Compatible / FreeSync)
- **Слой совместимости:** Steam + **Proton Experimental** (non-Steam shortcut → `LaunchGTAIV.exe`)
- **Антиалиасинг и цветокоррекция:** `vkbasalt` + `lib32-vkbasalt`

---

## Как запустить игру на Linux (пошагово)

### 1. Установите `vkBasalt` (обязательно и 32-bit версию)
Движок GTA IV (`GTAIV.exe`) — **32-битное приложение**, поэтому одного 64-битного пакета недостаточно.

На Arch Linux:
```bash
sudo pacman -S vkbasalt lib32-vkbasalt
```
*(Для других дистрибутивов установите оба пакета — `x86_64` и `i686`/`32-bit` версии `vkbasalt`.)*

### 2. Добавьте игру в Steam
1. Добавьте `LaunchGTAIV.exe` из папки с установленной **GTA Vice City Nextgen Edition** как стороннюю игру в Steam (`Add a Non-Steam Game`).
2. В свойствах игры → **Compatibility** выберите **Proton Experimental** (игру можно запускать напрямую через `LaunchGTAIV.exe`, минуя сторонний лаунчер `vcNElaunch.exe`).
3. Один раз запустите игру, чтобы Steam создал Wine-префикс.

### 3. Отключите несовместимый Windows ENB и проблемные плагины
В сборке Nextgen Edition по умолчанию могут присутствовать обёртки Direct3D9/ENB (`d3d9.dll`, `dax.dll`, `dsound.dll`) и `ZolikaPatch.asi`. Под Proton/DXVK они вызывают вылеты, статтеры и критическое падение FPS.
- Переименуйте их в `*.bak` (`d3d9.dll.bak`, `dax.dll.bak`, `dsound.dll.bak`, `ZolikaPatch.asi.bak`) — скрипт `install.sh` делает это автоматически.
- Для корректного освещения без ENB используйте стандартные файлы без ENB из папки `data_launch/enb/del_enb/` (обычно лаунчер копирует их при отключении ENB в настройках, либо это можно сделать вручную).

### 4. Установите конфиги и пресет из этого репозитория
```bash
./install.sh "/путь/к/папке/GTA Vice City Nextgen Edition"
```
По умолчанию шейдеры ставятся в `~/.local/share/vkBasalt/vcne-shaders` (путь **не должен содержать пробелов** — подробнее ниже).  
Если хотите также применить микропатч анимации Uzi (`gun@uzi` → `gun@tec9`), добавьте флаг `--apply-patches`:
```bash
./install.sh --apply-patches "/путь/к/папке/GTA Vice City Nextgen Edition"
```

### 5. Пропишите параметры запуска в Steam
В **Properties → Launch Options** добавьте:
```text
ENABLE_VKBASALT=1 %command%
```
При первом входе в игру нажмите `Home`, чтобы убедиться, что `vkBasalt` переключает сглаживание и цвет на лету.

---

## Что именно ускоряет и стабилизирует игру

### 1. Тонкая настройка DXVK (`game/dxvk.conf`)
Под Proton рендер D3D9 работает через **DXVK** (трансляция в Vulkan). Файл `dxvk.conf` в корне игры решает сразу три проблемы движка RAGE:

| Параметр | Значение | Зачем это нужно |
|---|---|---|
| `d3d9.maxFrameLatency` / `dxgi.maxFrameLatency` | `1` | Очередь кадров в 1 кадр — убирает «вязкое» управление и снижает input lag. |
| `d3d9.presentInterval` | `0` | Отключает внутренний блокирующий V-Sync игры (синхронизацией управляет VRR/лимит FPS). |
| `d3d9.maxFrameRate` | `59` | Ограничивает FPS на 1 кадр ниже частоты 60 Гц монитора — кадр всегда попадает в диапазон VRR без разрывов и задержек V-Sync. *(Для 120/144 Гц поставьте например `117`/`141` или уберите лимит.)* |
| `d3d9.deviceLossOnFocusLoss` | `False` | Предотвращает зависания/вылеты при `Alt+Tab` в Wayland. |
| `dxgi.maxDeviceMemory` / `dxgi.maxSharedMemory` / `d3d9.maxAvailableMemory` | `3072` | Выделяет игре безопасные 3 ГБ виртуальной/видеопамяти в рамках 32-bit LAA (без переполнения адресного пространства). |
| `d3d9.textureMemory` | `512` | Кэш managed-текстур 512 МБ — заметно уменьшает подгрузки и пропадание текстур при резком повороте камеры в 4K. |
| `dxvk.numCompilerThreads` | `8` | Многопоточная компиляция Vulkan-шейдеров — быстрее прогревается кэш и меньше микрофризов. |
| `dxvk.enableMemoryDefrag` | `True` | Дефрагментация VRAM — стабильный фреймтайм при длительных игровых сессиях. |

### 2. Параметры движка (`game/commandline.txt`)
```text
-norestrictions
-nomemrestrict
-percentvidmem 100
-width 3840
-height 2160
-refreshrate 60
-fullscreen
```
- `-norestrictions -nomemrestrict -percentvidmem 100` снимают искусственные лимиты GTA IV на выбор настроек графики и доступную видеопамять.
- Разрешение и частоту (`3840x2160 @ 60`) при необходимости поменяйте под свой монитор.

### 3. Расширение пулов памяти и стриминга (`game/pc/stream.ini` + `game/IVTweaker.ini`)
- **`pc/stream.ini`**: все значения (`virtual`, `physical`, `virtual_optimised`, `physical_optimised`) увеличены с `204800` до **`307200`** (300 МБ).
- **`IVTweaker.asi` + `IVTweaker.ini`**:
  - `ModLoader=1`, `LimitAdjuster=1`, `Logs=0` (отключён лишний дисковый лог);
  - `MaxGameHeap=300000`, `PedBudget=50000000`, `VehicleBudget=40000000`;
  - расширены пулы зданий, объектов, транспорта, педов и WTD-архивов (`MaxBuildings=32000`, `MaxWTDFiles=9000` и др.).
  
В связке с `dxvk.conf` это убирает «мыло» и пропадающие дороги/здания при быстрой езде по городу на 4K-разрешении.

### 4. Нативный `vkBasalt` вместо Windows ENB (`game/vkBasalt.conf.template` + `vkBasalt_shaders/`)
Windows ENB добавляет тяжёлый прокси поверх D3D9, что под Wine/Proton часто либо не стартует, либо режет FPS вдвое. Вместо этого используется **`vkBasalt`** — нативный Vulkan-слой постобработки, который работает уже *после* DXVK почти без потерь производительности:
- Активный пресет: `effects = smaa:colourfulness` (переключается в реальном времени клавишей **`Home`**).
- **SMAA (`luma`, threshold `0.08`, 32 шага)**: убирает лесенки без мыла и зернистости, в отличие от FXAA.
- **Colourfulness** (`bacondither`): возвращает сочность и контрастность неонового Вайс-Сити без перегруза GPU.
- В конфиге также подготовлены пути для `magicbloom` и `filmicpass` — при желании их можно дописать в строку `effects = smaa:colourfulness:magicbloom` в `vkBasalt.conf`.

> **Важная особенность `vkBasalt`:** парсер путей в `vkBasalt.conf` **вырезает пробелы из путей** к шейдерам и текстурам! Поэтому **нельзя** класть `vkBasalt_shaders` внутрь `Program Files/GTA Vice City Nextgen Edition/`. Храните папку `vkBasalt_shaders` в пути без пробелов (например, `~/.local/share/vkBasalt/vcne-shaders` или прямо в корне каталога префикса Steam без пробелов).

### 5. Микропатч анимации (`patches/`)
- `patches/default.ide.patch` и `patches/WeaponInfo.xml.patch` переключают группу анимации для Uzi (`w_uzi`) с `gun@uzi` на `gun@tec9`.

### 6. Системные настройки Linux, Hyprland и Steam (`system/`)
В папке `system/` лежат референсные настройки, которые дополняют игровой пресет:
- **`system/hyprland-vrr.conf`**: отключение tearing (`allow_tearing = false`), включение VRR только в полноэкранном режиме (`misc.vrr = 2`) и переменных NVIDIA `__GL_GSYNC_ALLOWED=1`, `__GL_VRR_ALLOWED=1`.
- **`system/steam-wrapper.sh`**: обёртка запуска Steam с `-cef-disable-gpu` (убирает лаги веб-оверлея `Shift+Tab` на NVIDIA/Wayland) и глобальным капом 60 FPS для Proton (`DXVK_CONFIG`, `VKD3D_FRAME_RATE=60`).

---

## Состав репозитория

- `install.sh` — автоматический установщик конфигов, `IVTweaker`, шейдеров `vkBasalt` и опциональных патчей.
- `game/` — `commandline.txt`, `dxvk.conf`, `IVTweaker.asi`, `IVTweaker.ini`, `modloader/modloader.ini`, `pc/stream.ini`, `vkBasalt.conf.template`.
- `vkBasalt_shaders/` — шейдеры и текстуры ReShade (`Colourfulness.fx`, `MagicBloom.fx`, `FilmicPass.fx` и базовые `.fxh`).
- `patches/` — unified-патчи для `common/data/default.ide` и `common/data/WeaponInfo.xml`.
- `system/` — референсы для Steam и Hyprland (`steam-wrapper.sh`, `hyprland-vrr.conf`).

---

## Примечания и авторство

- Оригинальные файлы игры (`.exe`, `.img`, `.rpf`, озвучка и тексты локализации, например GamesVoice) в репозиторий **не включены** — их нужно устанавливать отдельно.
- **GTA Vice City Nextgen Edition** — проект Revolution Team.
- **IVTweaker** — лимит-аджустер и ModLoader для GTA IV.
- **vkBasalt** — Vulkan post-processing layer для Linux.
- **ReShade shaders** (`crosire/reshade-shaders`), **Colourfulness** (`bacondither`), **MagicBloom** (`luluco250`), **FilmicPass** — открытые шейдеры со своими лицензиями (указаны в заголовках `.fx`/`.fxh` файлов в `vkBasalt_shaders/`).
