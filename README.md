# Dropdeck

Нативная macOS-утилита — **полка (shelf) для быстрого перемещения файлов
через drag-and-drop**. Живёт в строке меню. Перетаскиваешь файл из Finder в
окошко Dropdeck — он «прилипает»; затем перетаскиваешь его оттуда в любое другое
приложение (VS Code, мессенджер, папку). Удобно, когда нужно перенести файл
между приложениями, не держа открытыми оба окна одновременно.

> Идея в духе Dropover/Yoink, но минималистичная и под свои нужды.

---

## Возможности

- **Иконка в строке меню** (⬇️), без иконки в Dock. Клик — открыть/закрыть полку.
- **Окно не закрывается само.** В отличие от обычного поповера, полка остаётся
  открытой при клике мимо — чтобы было удобно таскать файлы между приложениями.
  Закрывается только крестиком или повторным кликом по иконке.
- **Drag IN** — перетаскивание файлов из Finder в полку (можно несколько сразу).
  Файл хранится как **ссылка** (bookmark), оригинал не копируется.
- **Drag OUT** — перетаскивание файла из полки в другое приложение создаёт
  **копию** (оригинал не трогается). После успешного переноса элемент **сразу
  удаляется** из полки.
- **Очистка** — по одному (крестик у строки) или всё сразу (корзина в шапке).
- **Сохранение между сессиями** — полка восстанавливается после перезапуска.
- **Автозапуск** — переключатель «Запускать при входе» (меню ⚙️).
- **Мультимонитор** — пока полка открыта, она автоматически переезжает на тот
  экран, где ты работаешь (по клику в окно/при переключении приложения).
- Недоступные файлы (перемещённые/удалённые) помечаются и приглушаются.

---

## Как это работает

### Поведение
1. Качаешь/находишь файл в Finder.
2. Перетаскиваешь его в окошко Dropdeck → строка с иконкой и именем.
3. Идёшь в другое приложение и перетаскиваешь файл из полки туда → копия.
4. Элемент пропадает из полки после переноса.

### Архитектура (кратко)
- **Swift + SwiftUI** для интерфейса, **AppKit** для строки меню, плавающего
  окна и drag-and-drop (там, где SwiftUI недостаточно управляем).
- Своё окно — подкласс `NSPanel` с `hidesOnDeactivate = false` (не прячется
  при потере фокуса), вместо `MenuBarExtra`.
- Drag-out реализован через `NSDraggingSource`: операция жёстко `.copy`, а
  удаление из полки — в колбэке завершения, только при успешном дропе.
- Файлы хранятся как security-bookmarks (надёжнее простого пути при перемещении).

Подробности — в [ARCHITECTURE.md](ARCHITECTURE.md). Исходные требования —
в [REQUIREMENTS.md](REQUIREMENTS.md).

### Где хранятся данные
Полка сохраняется в JSON:
```
~/Library/Application Support/Dropdeck/shelf.json
```
Хранятся только ссылки (bookmarks) и даты добавления — не содержимое файлов.
Сбросить полку: `make reset` (или удалить этот файл).

---

## Требования

- **macOS 14 (Sonoma)** или новее.
- **Xcode 26** (или новее) с инструментами командной строки.
- **[XcodeGen](https://github.com/yonaskolb/XcodeGen)** — генерирует `.xcodeproj`
  из `project.yml`. Установка: `brew install xcodegen`.
  > Файл `Dropdeck.xcodeproj` закоммичен, поэтому открыть и собрать проект можно
  > и без XcodeGen. XcodeGen нужен, только если меняешь состав файлов/настройки
  > через `project.yml` и хочешь перегенерировать проект (`make generate`).

---

## Сборка и запуск

Всё через `Makefile`. Список команд — `make help`.

| Команда | Что делает |
|---|---|
| `make run` | Собрать Debug и запустить приложение |
| `make build` | Собрать Debug |
| `make release` | Собрать Release |
| `make dist` | Собрать Release и упаковать в `dist/Dropdeck.zip` для передачи |
| `make install` | Собрать Release и установить в `/Applications` |
| `make generate` | Перегенерировать `Dropdeck.xcodeproj` из `project.yml` |
| `make open` | Открыть проект в Xcode |
| `make stop` | Завершить запущенное приложение |
| `make clean` | Удалить каталог сборки `build/` |
| `make reset` | Очистить сохранённую полку (данные приложения) |

Быстрый старт:
```sh
make run
```
После запуска ищи иконку ⬇️ в строке меню (справа вверху).

### Вручную, без Makefile
```sh
xcodegen generate                      # если меняли project.yml
xcodebuild -project Dropdeck.xcodeproj \
           -scheme Dropdeck \
           -configuration Debug \
           -derivedDataPath build build
open build/Build/Products/Debug/Dropdeck.app
```

---

## Структура проекта

```
dropover/
├── project.yml                 # описание проекта для XcodeGen
├── Dropdeck.xcodeproj           # сгенерированный проект (закоммичен)
├── Makefile                    # команды сборки/запуска/раздачи
├── README.md                   # этот файл
├── ARCHITECTURE.md             # технический дизайн
├── REQUIREMENTS.md             # требования
├── Resources/
│   ├── Info.plist              # LSUIElement = YES (без Dock-иконки)
│   └── Assets.xcassets         # иконка приложения
└── Sources/
    ├── DropdeckApp.swift         # точка входа (@main)
    ├── AppDelegate.swift        # .accessory, поднимает StatusItemController
    ├── MenuBar/
    │   ├── StatusItemController.swift  # иконка трея, позиционирование, мультимонитор
    │   └── ShelfPanel.swift            # NSPanel, не закрывается сам
    ├── Model/
    │   ├── ShelfItem.swift             # элемент полки
    │   └── ShelfStore.swift            # хранилище + мутации + persistence
    ├── Services/
    │   ├── PersistenceService.swift    # JSON в Application Support
    │   └── LoginItemService.swift      # автозапуск (SMAppService)
    └── Views/
        ├── ShelfView.swift             # содержимое панели + drag IN
        ├── ShelfHeaderView.swift       # шапка: счётчик, очистить, ⚙️, крестик
        ├── FileRowView.swift           # строка файла + drag OUT (NSDraggingSource)
        └── EmptyShelfView.swift        # пустое состояние
```

---

## Передача коллеге

Собери архив:
```sh
make dist        # → dist/Dropdeck.zip
```

⚠️ Приложение подписано **ad-hoc** (без сертификата Apple Developer и без
нотаризации). На чужом Mac первый запуск заблокирует Gatekeeper. Коллеге нужно
**один раз** сделать любое из:

- Правый клик по `Dropdeck.app` → **Open** → ещё раз **Open** в диалоге.
- Или снять карантин в терминале:
  ```sh
  xattr -dr com.apple.quarantine /путь/к/Dropdeck.app
  ```

Для «настоящей» раздачи без этих плясок нужны **Developer ID + нотаризация**
(аккаунт Apple Developer, 99 $/год). Это можно настроить позже.

---

## Заметки

- Язык Swift в проекте — режим **5.0** (компилятор Xcode 26), чтобы не упираться
  в строгую concurrency-диагностику Swift 6 на раннем этапе.
- Bundle ID: `org.tarantool.dropdeck`.
- Если `brew install xcodegen` не качается из-за корпоративного прокси
  (блокировка `ghcr.io`/`objects.githubusercontent.com`) — собирай через
  закоммиченный `Dropdeck.xcodeproj`, XcodeGen для сборки не обязателен.
