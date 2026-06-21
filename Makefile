# Dropdeck — команды сборки, запуска и раздачи.
# Список целей: make help

APP_NAME    := Dropdeck
PROJECT     := $(APP_NAME).xcodeproj
SCHEME      := $(APP_NAME)
SPEC        := project.yml
DERIVED     := build
DIST        := dist

DEBUG_APP   := $(DERIVED)/Build/Products/Debug/$(APP_NAME).app
RELEASE_APP := $(DERIVED)/Build/Products/Release/$(APP_NAME).app
ZIP         := $(DIST)/$(APP_NAME).zip
APP_SUPPORT := $(HOME)/Library/Application Support/$(APP_NAME)

XCODEBUILD  := xcodebuild -project $(PROJECT) -scheme $(SCHEME) -derivedDataPath $(DERIVED) -quiet

.DEFAULT_GOAL := help

## help: показать список команд
.PHONY: help
help:
	@echo "Dropdeck — доступные команды:"
	@grep -E '^## ' $(MAKEFILE_LIST) | sed 's/^## /  make /'

## generate: перегенерировать Dropdeck.xcodeproj из project.yml (нужен xcodegen)
.PHONY: generate
generate:
	@if command -v xcodegen >/dev/null 2>&1; then \
		echo "→ xcodegen generate"; \
		xcodegen generate --spec $(SPEC); \
	else \
		echo "xcodegen не найден — использую закоммиченный $(PROJECT)"; \
	fi

## build: собрать Debug
.PHONY: build
build: generate
	@echo "→ сборка Debug"
	@$(XCODEBUILD) -configuration Debug build

## release: собрать Release
.PHONY: release
release: generate
	@echo "→ сборка Release"
	@$(XCODEBUILD) -configuration Release build

## run: собрать Debug и запустить приложение
.PHONY: run
run: stop build
	@echo "→ запуск $(APP_NAME)"
	@open "$(DEBUG_APP)"

## stop: завершить запущенное приложение
.PHONY: stop
stop:
	@pkill -x $(APP_NAME) 2>/dev/null && echo "→ остановлено" || true

## dist: собрать Release и упаковать в dist/Dropdeck.zip для передачи
.PHONY: dist
dist: release
	@mkdir -p $(DIST)
	@rm -f "$(ZIP)"
	@/usr/bin/ditto -c -k --keepParent "$(RELEASE_APP)" "$(ZIP)"
	@echo "→ архив готов: $(ZIP)"

## install: собрать Release и установить в /Applications
.PHONY: install
install: release
	@rm -rf "/Applications/$(APP_NAME).app"
	@/usr/bin/ditto "$(RELEASE_APP)" "/Applications/$(APP_NAME).app"
	@echo "→ установлено: /Applications/$(APP_NAME).app"

## open: открыть проект в Xcode
.PHONY: open
open: generate
	@open $(PROJECT)

## clean: удалить каталог сборки build/
.PHONY: clean
clean:
	@rm -rf $(DERIVED)
	@echo "→ build/ удалён"

## reset: очистить сохранённую полку (данные приложения)
.PHONY: reset
reset:
	@rm -rf "$(APP_SUPPORT)"
	@echo "→ данные полки удалены: $(APP_SUPPORT)"
