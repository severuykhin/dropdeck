# CLAUDE.md — рабочие заметки для агента

Контекст проекта Dropdeck для быстрого подхвата. Подробности для людей — в
[README.md](README.md), [ARCHITECTURE.md](ARCHITECTURE.md),
[REQUIREMENTS.md](REQUIREMENTS.md). Здесь — то, что важно именно при работе с кодом.

## Что это
Нативная macOS-утилита: полка в строке меню для drag-and-drop переноса файлов
между приложениями. Перетащил из Finder в полку → перетащил из полки в другое
приложение (копией). Язык общения с пользователем — **русский**.

## Стек и факты
- Swift, **языковой режим 5.0** (намеренно, не Swift 6 — чтобы не упираться в
  строгую concurrency; компилятор при этом Xcode 26).
- SwiftUI + AppKit. macOS 14+. **Без App Sandbox.** Accessory-приложение (нет Dock).
- Bundle ID: `org.tarantool.dropdeck`.
- Проект генерируется **XcodeGen** из `project.yml`. `Dropdeck.xcodeproj`
  закоммичен (можно собирать и без xcodegen).

## Сборка / запуск (всегда через Makefile)
- `make run` — собрать Debug и запустить (сам делает stop + generate + build + open)
- `make build` / `make release` / `make dist` / `make install`
- `make generate` — перегенерировать .xcodeproj (после правок `project.yml`)
- `make stop` / `make clean` / `make reset` (reset = очистить данные полки)
- Сборка кладётся в `build/` (gitignored), артефакт раздачи — в `dist/` (gitignored).

## ⚠️ Подводные камни среды (важно!)
1. **Не использовать `cd` в Bash-командах.** В zsh-профиле пользователя есть
   `chpwd`-хук (GVM), который падает с `ERROR: GVM_ROOT not set` и **обрывает
   всю команду**. Работать по абсолютным путям; для make — `make -C <path>`.
2. **Сеть за корпоративным прокси.** `github.com`/`api.github.com` доступны, но
   **скачивание бинарных артефактов заблокировано** (`ghcr.io`,
   `objects.githubusercontent.com` → 403). Поэтому `brew install` бинарных
   пакетов не работает. XcodeGen уже установлен вручную пользователем в
   `/opt/homebrew/bin/xcodegen`. Команды с сетью требуют отключения песочницы
   (`dangerouslyDisableSandbox`), но прокси всё равно режет CDN артефактов.

## Карта кода (Sources/)
- `DropdeckApp.swift` / `AppDelegate.swift` — вход; `.accessory`, поднимает контроллер.
- `MenuBar/StatusItemController.swift` — иконка трея, показ/скрытие, **позиционирование
  и мультимониторное слежение**, анимация открытия (fade окна на уровне AppKit).
- `MenuBar/ShelfPanel.swift` — `NSPanel`, `hidesOnDeactivate=false` (не закрывается сам).
- `MenuBar/PanelState.swift` — `@Published isOpen`, драйвит анимацию открытия.
- `Model/ShelfItem.swift`, `Model/ShelfStore.swift` — модель + мутации + персист.
- `Services/PersistenceService.swift` — JSON в `~/Library/Application Support/Dropdeck/shelf.json`
  (хранятся bookmarks + даты, не содержимое).
- `Services/LoginItemService.swift` — автозапуск (SMAppService).
- `Views/ShelfView.swift` — содержимое панели + приём drop (drag IN).
- `Views/FileRowView.swift` — **самый тонкий файл**: строка-плашка = AppKit
  `NSDraggingSource` (drag OUT), hover, кнопка удаления.
- `Views/ShelfHeaderView.swift`, `EmptyShelfView.swift`, `HoverButtonStyle.swift`.

## Поведенческие инварианты (не сломать при правках FileRowView)
- Drag OUT — операция всегда `.copy` (оригинал не трогаем).
- Элемент удаляется из полки **только при успешном дропе** (`endedAt`, операция
  непустая и не `.delete`).
- Если дроп пришёлся **на саму полку** (`window.frame.contains(screenPoint)`) —
  это «передумал», элемент НЕ удаляем.
- Вся плашка перетаскиваема; клики по крестику отделяются через `hitTest`.
- Имя файла — одна строка, обрезка по центру, низкое сопротивление сжатию
  (иначе длинное имя выталкивает иконку/крестик за край).
- Полка дедуплицирует по пути файла.

## Анимации (после правок «быстрее/плавнее»)
- Открытие: затухание прозрачности **самого окна** через `NSAnimationContext`
  (GPU, гладко) + лёгкий SwiftUI `scaleEffect` 0.96→1.0, `easeOut` 0.15с.
- Не анимировать scale поверх `.regularMaterial` — пере-расчёт блюра даёт jank.
- Hover — только подсветка фона/«пилюли», `easeOut` ~0.09с.

## Процессы / стиль
- Коммитить только по явной просьбе пользователя. Build/dist — в .gitignore.
- После правок UI: пересобрать (`make run`) и попросить проверить вживую
  (drag-and-drop и hover через автотесты не проверить).
- Документы поддерживать в актуальном состоянии при изменении поведения.
