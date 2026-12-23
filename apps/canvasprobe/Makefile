# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

ifndef WIRED_ROOT_BUILD
.PHONY: clean package build run release
package:
	$(MAKE) -C ../.. package-canvasprobe
build:
	$(MAKE) -C ../.. package-canvasprobe
run:
	$(MAKE) -C ../.. run-canvasprobe
release:
	$(MAKE) -C ../.. release-canvasprobe
clean:
	$(MAKE) -C ../.. clean-canvasprobe
else

CANVASPROBE_BUILD := apps/canvasprobe/build
CANVASPROBE_DIR := $(CANVASPROBE_BUILD)/canvasprobe
.PHONY: clean-canvasprobe
clean-canvasprobe:
	rm -rf apps/canvasprobe/build

.PHONY: package-canvasprobe standalone-canvasprobe run-canvasprobe
CANVASPROBE_ARCHIVE := $(CANVASPROBE_DIR)/pax01.sw3z
CANVASPROBE_INPUTS = $(shell find apps/canvasprobe/content ! -name .DS_Store 2>/dev/null)

standalone-canvasprobe: standalone-system package-canvasprobe
	mkdir -p "$(SYSTEM_RESOURCES)/apps/canvasprobe"
	@rm -f "$(SYSTEM_RESOURCES)/apps/canvasprobe/app.json" "$(SYSTEM_RESOURCES)/apps/canvasprobe/canvasprobe.sw3z" \
		"$(SYSTEM_RESOURCES)/apps/canvasprobe/canvasprobe.sw3z.manifest.json"
	cp "$(CANVASPROBE_ARCHIVE)" "$(CANVASPROBE_ARCHIVE).manifest.json" "$(SYSTEM_RESOURCES)/apps/canvasprobe/"

run-canvasprobe: standalone-canvasprobe
	"$(SYSTEM_BIN)/$(notdir $(ENGINE_BIN))" +set fs_installpath "$(SYSTEM_INSTALL)" +set cl_startApp canvasprobe $(EXTRA_ARGS)

$(CANVASPROBE_ARCHIVE): Makefile apps/canvasprobe/Makefile apps/canvasprobe/app.json apps/canvasprobe/content $(CANVASPROBE_INPUTS) $(SW3Z_BIN)
	mkdir -p "$(CANVASPROBE_DIR)"
	@set -eu; stage=$$(mktemp -d "$(@D)/stage.XXXXXX"); \
	trap 'rm -rf "$$stage"' EXIT; \
	cp -R apps/canvasprobe/content/. "$$stage/"; \
	cp apps/canvasprobe/app.json "$$stage/"; \
	$(SW3Z_BIN) a -x "**/.DS_Store" -x ".DS_Store" "$@" "$$stage"

package-canvasprobe: $(CANVASPROBE_ARCHIVE)
	@rm -f "$(CANVASPROBE_DIR)/canvasprobe.sw3z" "$(CANVASPROBE_DIR)/canvasprobe.sw3z.manifest.json"
	cp apps/canvasprobe/app.json "$(CANVASPROBE_DIR)/"
	$(SW3Z_BIN) manifest create --id canvasprobe.content.client --owner canvasprobe \
		--version "$(SOURCE_VERSION)" --role client --os any --arch any \
		--abi wired-content-v1 --provides canvasprobe.client \
		--file "pax01.sw3z=$(CANVASPROBE_ARCHIVE)" --out "$(CANVASPROBE_ARCHIVE).manifest.json"
	python3 tools/check_app_package.py "$(SW3Z_BIN)" "$(CANVASPROBE_DIR)"

# Use a private CMake cache. PRODUCT_NAME controls the writable profile
# and must never leak into the next q3now build.
.PHONY: release-canvasprobe _bundle-canvasprobe
release-canvasprobe: package-system package-canvasprobe
	$(MAKE) _bundle-canvasprobe BUILD_DIR=$(CANVASPROBE_BUILD)/runtime \
	  PRODUCT_NAME=canvasprobe USE_WASM=0 CMAKE_EXTRA_FLAGS="$(CMAKE_EXTRA_FLAGS) -DBUILD_GAME_LIBRARIES=OFF" \
	  SYSTEM_ARCHIVE="$(SYSTEM_ARCHIVE)" VERSION="$(VERSION)" SOURCE_VERSION="$(SOURCE_VERSION)"

SKULL_STAGE := $(CANVASPROBE_BUILD)/release
SKULL_ROOT := $(SKULL_STAGE)/canvasprobe$(CHANNEL_SUFFIX)
SKULL_NAME := $(CANVASPROBE_BUILD)/canvasprobe$(CHANNEL_SUFFIX)-$(VERSION)
ifeq ($(UNAME_S),Darwin)
SKULL_ROOT := $(SKULL_ROOT).app
SKULL_BIN := $(SKULL_ROOT)/Contents/MacOS
SKULL_DATA := $(SKULL_ROOT)/Contents/Resources
SKULL_OUT := $(SKULL_NAME)-macos-$(UNAME_M).zip
else
SKULL_BIN := $(SKULL_ROOT)
SKULL_DATA := $(SKULL_ROOT)
ifdef IS_WINDOWS
SKULL_OUT := $(SKULL_NAME)-windows-$(GAME_ARCH).zip
else
SKULL_OUT := $(SKULL_NAME)-linux-$(UNAME_M).tar.gz
endif
endif

_bundle-canvasprobe: _build-stamp build-engine
	@test -x "$(ENGINE_BIN)" && test -n "$(strip $(SYSTEM_RENDERERS))"
	rm -rf "$(SKULL_STAGE)"
	mkdir -p "$(SKULL_BIN)" "$(SKULL_DATA)/system" "$(SKULL_DATA)/apps/canvasprobe"
	cp "$(ENGINE_BIN)" "$(SKULL_BIN)/"
	$(call install_libs,$(SKULL_BIN))
	$(call install_sentry_handler,$(SKULL_BIN))
	cp "$(SYSTEM_ARCHIVE)" "$(SKULL_DATA)/system/"
	cp "$(CANVASPROBE_ARCHIVE)" "$(CANVASPROBE_ARCHIVE).manifest.json" "$(SKULL_DATA)/apps/canvasprobe/"
	python3 tools/check_app_package.py "$(SW3Z_BIN)" "$(SKULL_DATA)/apps/canvasprobe"
	cp -R LICENSE LICENSES THIRD_PARTY_LICENSES.md "$(SKULL_DATA)/"
ifeq ($(UNAME_S),Darwin)
	cp "$(BUILT_APP)/Contents/Info.plist" "$(SKULL_ROOT)/Contents/"
	plutil -replace CFBundleExecutable -string canvasprobe "$(SKULL_ROOT)/Contents/Info.plist"
	plutil -remove CFBundleIconFile "$(SKULL_ROOT)/Contents/Info.plist"
	$(CC) -Os -DWIRED_BINARY='"$(notdir $(ENGINE_BIN))"' apps/canvasprobe/launch_macos.c -o "$(SKULL_BIN)/canvasprobe"
	@set -e; for lib in "$(SKULL_BIN)"/*.dylib; do \
	  codesign --force --options runtime --sign "$(CODESIGN_IDENTITY)" "$$lib"; \
	done
	codesign --force --options runtime --entitlements distros/common/packaging/macos/wired.entitlements \
	  --sign "$(CODESIGN_IDENTITY)" "$(SKULL_BIN)/$(notdir $(ENGINE_BIN))"
	codesign --force --options runtime --sign "$(CODESIGN_IDENTITY)" "$(SKULL_ROOT)"
	codesign --verify --deep --strict "$(SKULL_ROOT)"
	ditto -c -k --keepParent "$(SKULL_ROOT)" "$(SKULL_OUT)"
else ifdef IS_WINDOWS
	@for dll in $(SYSTEM_LIBS); do cp "$$dll" "$(SKULL_BIN)/" || exit 1; done
	printf '%s\r\n' '@echo off' 'cd /d "%~dp0"' '"$(notdir $(ENGINE_BIN))" +set cl_startApp canvasprobe %*' >"$(SKULL_ROOT)/canvasprobe.cmd"
	powershell -Command "Compress-Archive -Path '$(SKULL_ROOT)' -DestinationPath '$(SKULL_OUT)' -Force"
else
	printf '%s\n' '#!/bin/sh' 'cd "$$(dirname "$$0")" || exit 1' \
	  'exec "./$(notdir $(ENGINE_BIN))" +set cl_startApp canvasprobe "$$@"' >"$(SKULL_ROOT)/canvasprobe"
	chmod +x "$(SKULL_ROOT)/canvasprobe"
	tar czf "$(SKULL_OUT)" -C "$(SKULL_STAGE)" "$(notdir $(SKULL_ROOT))"
endif
	@test -s "$(SKULL_OUT)"
	@echo "Canvas Probe release ready at $(SKULL_OUT)"

endif
