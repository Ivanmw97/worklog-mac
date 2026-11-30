SHELL := /bin/bash

PROJECT := App/Worklog.xcodeproj
DERIVED := build
PRODUCTS := $(DERIVED)/Build/Products
APP := $(PRODUCTS)/Debug/Worklog.app
DEMO := $(DERIVED)/demo
INSTALL_DIR := /Applications
SWIFT_SOURCES := App WorklogKit/Package.swift WorklogKit/Sources WorklogKit/Tests
XCODEBUILD := xcodebuild -project $(PROJECT) -scheme Worklog -destination 'platform=macOS' \
	-derivedDataPath $(DERIVED) -quiet

.DEFAULT_GOAL := help
.PHONY: help test test-core test-app build run demo install screenshot format format-check clean

help: ## Muestra esta ayuda
	@awk -F ':.*## ' '/^[a-z-]+:.*## / { printf "  make %-14s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

test: test-core test-app ## Ejecuta todas las pruebas

test-core: ## Pruebas del paquete WorklogKit
	@set -o pipefail; swift test --package-path WorklogKit 2>&1 | tee test-output.txt

test-app: ## Pruebas de la app
	@rm -rf /tmp/worklog-tests
	@set -o pipefail; $(XCODEBUILD) test 2>&1 | tee app-test-output.txt
	@echo "Pruebas de la app correctas."

build: ## Compila la app
	@set -o pipefail; $(XCODEBUILD) build 2>&1 | tee build-output.txt

run: build ## Compila y abre la app
	open $(APP)

demo: build ## Abre la app con datos inventados
	@if pgrep -xq Worklog; then echo "Cierra Worklog antes de abrir la demo."; exit 1; fi
	python3 scripts/demo.py $(DEMO)
	WORKLOG_DATA_DIR="$(CURDIR)/$(DEMO)/data" $(APP)/Contents/MacOS/Worklog

install: ## Compila en modo Release y copia la app en Aplicaciones
	@set -o pipefail; $(XCODEBUILD) -configuration Release build 2>&1 | tee build-output.txt
	@pkill -x Worklog || true
	rm -rf "$(INSTALL_DIR)/Worklog.app"
	ditto "$(PRODUCTS)/Release/Worklog.app" "$(INSTALL_DIR)/Worklog.app"
	open "$(INSTALL_DIR)/Worklog.app"

screenshot: ## Captura una ventana: make screenshot NAME=borrador
	@test -n "$(NAME)" || { echo "Falta el nombre: make screenshot NAME=borrador"; exit 1; }
	@mkdir -p docs/images
	@echo "Haz clic en la ventana que quieras capturar."
	screencapture -o -w "docs/images/$(NAME).png"

format: ## Formatea el código con swift format
	swift format format --in-place --recursive --parallel $(SWIFT_SOURCES)

format-check: ## Avisa de lo que no cumple el formato
	swift format lint --recursive --parallel $(SWIFT_SOURCES)

clean: ## Borra los archivos de compilación
	rm -rf $(DERIVED) WorklogKit/.build test-output.txt app-test-output.txt build-output.txt
