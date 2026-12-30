APP_NAME := TouchBarStudio
APP_PATH := build/$(APP_NAME).app

.PHONY: all build run background icon dmg install clean

all: build

build:
	@./scripts/build.sh

run: build
	@pkill -x $(APP_NAME) 2>/dev/null || true
	@sleep 0.3
	@open "$(APP_PATH)"

background: build
	@pkill -x $(APP_NAME) 2>/dev/null || true
	@sleep 0.3
	@open "$(APP_PATH)" --args --background

icon:
	@./scripts/make_icns.sh --regenerate

dmg: build
	@./scripts/package_dmg.sh

install: build
	@pkill -x $(APP_NAME) 2>/dev/null || true
	@rm -rf "/Applications/$(APP_NAME).app"
	@cp -R "$(APP_PATH)" "/Applications/$(APP_NAME).app"
	@echo "Installed to /Applications/$(APP_NAME).app"
	@open "/Applications/$(APP_NAME).app"

clean:
	@rm -rf build
