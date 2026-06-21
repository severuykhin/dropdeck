# Dropdeck — архитектура

Технический дизайн под требования из [REQUIREMENTS.md](REQUIREMENTS.md).

- **Язык/UI:** Swift 6, SwiftUI как основной слой + AppKit для menu bar,
  плавающего окна и drag-and-drop (там, где SwiftUI недостаточно управляем).
- **Минимальная ОС:** macOS 14 (Sonoma). Сборка в Xcode 26.3 / SDK 15.
- **Без App Sandbox.** Dock-иконки нет (`LSUIElement` + `.accessory`).

---

## 1. Ключевые технические решения (самое важное)

Эти три места определяют всю архитектуру — остальное вокруг них.

### 1.1. Окно, которое НЕ закрывается само
Стандартный `MenuBarExtra` (SwiftUI) ведёт себя как поповер и прячется при
потере фокуса — это прямо противоречит требованию. Поэтому:

- Свой `NSStatusItem` в строке меню (не `MenuBarExtra`).
- Своё окно — подкласс `NSPanel`:
  - `isFloatingPanel = true`, уровень `.statusBar`;
  - `hidesOnDeactivate = false` — **не прячется** при клике мимо;
  - стиль `.nonactivatingPanel` — взаимодействие без перехвата фокуса у
    активного приложения (важно: пока ты тащишь файл, прежнее приложение
    остаётся «активным» в восприятии пользователя);
  - закрытие только явно — крестиком в шапке или повторным кликом по иконке.
- Позиционирование: при открытии вычисляем фрейм окна относительно фрейма
  кнопки статус-бара (привязка к трею).

### 1.2. Drag OUT = копия + удаление после успешного дропа
SwiftUI `.onDrag` не даёт ни контроля над типом операции (copy/move), ни
колбэка «дроп удался». Поэтому строка файла — это **AppKit-источник
перетаскивания** (`NSDraggingSource`), завёрнутый в `NSViewRepresentable`:

- На пастборд кладём `fileURL` оригинала.
- `draggingSession(_:sourceOperationMaskFor:)` → возвращаем **`.copy`**
  (никогда не `.move`, чтобы оригинал в Downloads не трогался).
- `draggingSession(_:endedAt:operation:)` → если итоговая операция непустая
  (дроп принят) → **удаляем элемент из полки**. Если дроп отменён (`[]`) —
  элемент остаётся.
- v1: кладём реальный `fileURL` (файл уже на диске). На будущее — переход на
  `NSFilePromiseProvider` для надёжного «копирования по запросу» в любые цели.

### 1.3. Drag IN
Приём файлов делаем на AppKit-вью полки (`registerForDraggedTypes([.fileURL])`)
либо через SwiftUI `.onDrop(of: [.fileURL])`. Несколько файлов за раз — все
добавляются. Берём `fileURL`, создаём `ShelfItem`.

---

## 2. Слои и модули

```
DropdeckApp (точка входа, @main)
└── AppDelegate
    ├── задаёт .accessory (нет Dock-иконки)
    ├── StatusItemController        — NSStatusItem, клик → toggle панели
    │   └── ShelfPanel (NSPanel)    — плавающее окно у трея
    │       └── ShelfView (SwiftUI) — шапка, список, пустое состояние
    │           ├── ShelfHeaderView — заголовок, «Очистить всё», крестик, ⚙︎
    │           └── FileRowView      — строка файла (NSViewRepresentable,
    │                                  drag source + кнопка удаления)
    ├── ShelfStore (ObservableObject)
    │   ├── items: [ShelfItem]
    │   ├── add / remove / clearAll
    │   └── ← PersistenceService (JSON в Application Support)
    └── LoginItemService            — SMAppService (автозапуск, тоггл)
```

### Модель данных
```swift
struct ShelfItem: Identifiable, Codable {
    let id: UUID
    var bookmarkData: Data    // надёжнее чистого пути при перемещении файла
    var addedAt: Date
    // вычисляемое при резолве: url, displayName, icon (NSWorkspace)
}
```

- Хранится **bookmark** (без security-scope, т.к. без песочницы) + дата.
- При запуске резолвим bookmark → `URL`. Если файл недоступен — элемент
  помечается «недоступен» (или удаляется; см. открытый вопрос).
- Иконка файла — `NSWorkspace.shared.icon(forFile:)`.

### Persistence
- Файл: `~/Library/Application Support/Dropdeck/shelf.json`.
- Сохраняем массив `ShelfItem` (Codable → JSON) при каждом изменении.
- Читаем при старте.

### Автозапуск
- `SMAppService.mainApp.register()` / `.unregister()`.
- Текущее состояние — `SMAppService.mainApp.status`.
- Тоггл в меню ⚙︎ внутри панели (+ пункт «Выйти»).

---

## 3. Жизненный цикл

1. Запуск → `AppDelegate` ставит `.accessory`, создаёт `StatusItemController`,
   поднимает `ShelfStore` (читает JSON, резолвит bookmarks).
2. Клик по иконке трея → панель открывается/закрывается, позиционируется у трея.
3. Drag IN → `ShelfStore.add(url)` → bookmark → сохранение JSON → UI обновляется.
4. Drag OUT → копия в цели → `endedAt` колбэк → `ShelfStore.remove(item)` →
   сохранение → UI обновляется.
5. «Очистить всё» / крестик удаления у строки → соответствующие методы стора.
6. Панель не закрывается сама; крестик в шапке прячет окно (данные живы).

---

## 4. Структура исходников

```
Dropdeck/
├── project.yml                 # описание проекта (XcodeGen) — см. §5
├── Sources/
│   ├── DropdeckApp.swift         # @main, App + NSApplicationDelegateAdaptor
│   ├── AppDelegate.swift
│   ├── MenuBar/
│   │   ├── StatusItemController.swift
│   │   └── ShelfPanel.swift
│   ├── Views/
│   │   ├── ShelfView.swift
│   │   ├── ShelfHeaderView.swift
│   │   ├── FileRowView.swift          # NSViewRepresentable + drag source
│   │   └── EmptyShelfView.swift
│   ├── Model/
│   │   ├── ShelfItem.swift
│   │   └── ShelfStore.swift
│   └── Services/
│       ├── PersistenceService.swift
│       └── LoginItemService.swift
└── Resources/
    ├── Info.plist               # LSUIElement = YES
    └── Assets.xcassets          # иконка статус-бара (template image)
```

---

## 5. Сборка проекта

Xcode 26.3 установлен. Файла `.xcodeproj` пока нет. Варианты, как его создать
воспроизводимо из командной строки (нужно выбрать один — см. вопрос в чате):

- **A. XcodeGen** (рекомендую): описываем проект в `project.yml`, генерируем
  `.xcodeproj` командой `xcodegen generate`. Чисто, версионируется, легко
  менять. Требует `brew install xcodegen`.
- **B. Swift Package Manager**: `Package.swift` с executable-таргетом. Минус —
  возни с упаковкой в `.app` и `Info.plist` (LSUIElement) для GUI-агента.
- **C. Ручной `.xcodeproj`**: пишем `pbxproj` руками. Без доп. зависимостей,
  но более хрупко при изменениях.

Сборка/запуск после генерации:
`xcodebuild -scheme Dropdeck -configuration Debug` или открыть в Xcode.

---

## 6. Соответствие требованиям

| Требование | Где реализуется |
|---|---|
| Menu bar, без Dock | `AppDelegate` (.accessory) + `Info.plist` LSUIElement |
| Окно не закрывается само | `ShelfPanel` (hidesOnDeactivate=false) |
| Закрытие по крестику | `ShelfHeaderView` |
| Drag IN (ссылка на путь) | `ShelfView`/`FileRowView` + bookmark |
| Drag OUT = копия | `FileRowView` (NSDraggingSource, .copy) |
| Удаление после копирования | `draggingSession(endedAt:)` → `ShelfStore.remove` |
| Очистка по одному / всё | `FileRowView` / `ShelfHeaderView` → `ShelfStore` |
| Сохранение между сессиями | `PersistenceService` (JSON) |
| Только файлы из Finder | приём типа `.fileURL` |
| Автозапуск | `LoginItemService` (SMAppService) |

---

## 7. Риски / на проверку при реализации

- **Поведение цели при дропе.** `.copy` гарантирует, что оригинал не
  переместится. Что именно сделает приёмник (VS Code вставит/откроет, Finder
  скопирует) — зависит от приёмника; проверим на реальных целях.
- **`.nonactivatingPanel` + приём дропа и кликов** — проверить, что кнопки и
  drop работают без активации приложения.
- **Удаление сразу после копирования** vs промах мимо цели — отличаем по
  `operation` в `endedAt`.
- **Протухшие bookmarks** — стратегия отображения/очистки (открытый вопрос).
```
