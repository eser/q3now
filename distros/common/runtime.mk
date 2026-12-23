# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

# Use a private CMake cache. PRODUCT_NAME controls the writable profile
# and must never leak into the next q3now build.
shell_distros := $(filter-out q3now,$(DISTROS))
shell_targets := $(addprefix release-,$(shell_distros)) $(addprefix stage-,$(shell_distros))
.PHONY: $(shell_targets) _stage-runtime _archive-runtime
$(shell_targets): _distro-content
	$(MAKE) $(if $(filter release-%,$@),_archive-runtime,_stage-runtime) \
	  DISTRO=$(DISTRO) BUILD_DIR=$(DISTRO_BUILD)/runtime PRODUCT_NAME=$(DISTRO) \
	  USE_WASM=0 CMAKE_EXTRA_FLAGS="$(CMAKE_EXTRA_FLAGS) -DBUILD_GAME_LIBRARIES=OFF" \
	  VERSION="$(VERSION)" SOURCE_VERSION="$(SOURCE_VERSION)"

START_ARGS := $(if $(DISTRO_START),+set cl_startApp $(DISTRO_START))
RUNTIME_STAGE := $(DISTRO_BUILD)/release
RUNTIME_ROOT := $(RUNTIME_STAGE)/$(DISTRO)$(CHANNEL_SUFFIX)
RUNTIME_NAME := $(DISTRO_BUILD)/$(DISTRO)$(CHANNEL_SUFFIX)-$(VERSION)
ifeq ($(UNAME_S),Darwin)
RUNTIME_ROOT := $(RUNTIME_ROOT).app
RUNTIME_BIN := $(RUNTIME_ROOT)/Contents/MacOS
RUNTIME_DATA := $(RUNTIME_ROOT)/Contents/Resources
RUNTIME_OUT := $(RUNTIME_NAME)-macos-$(UNAME_M).zip
else
RUNTIME_BIN := $(RUNTIME_ROOT)
RUNTIME_DATA := $(RUNTIME_ROOT)
ifdef IS_WINDOWS
RUNTIME_OUT := $(RUNTIME_NAME)-windows-$(GAME_ARCH).zip
else
RUNTIME_OUT := $(RUNTIME_NAME)-linux-$(UNAME_M).tar.gz
endif
endif

_stage-runtime: _build-stamp build-wired
	@test -x "$(ENGINE_BIN)" && test -n "$(strip $(SYSTEM_RENDERERS))"
	rm -rf "$(RUNTIME_STAGE)"
	mkdir -p "$(RUNTIME_BIN)" "$(RUNTIME_DATA)"
	cp "$(ENGINE_BIN)" "$(RUNTIME_BIN)/"
	$(call install_libs,$(RUNTIME_BIN))
	$(call install_sentry_handler,$(RUNTIME_BIN))
	cp -R "$(DISTRO_CONTENT)/." "$(RUNTIME_DATA)/"
	cp -R LICENSE LICENSES THIRD_PARTY_LICENSES.md "$(RUNTIME_DATA)/"
ifeq ($(UNAME_S),Darwin)
	cp "$(BUILT_APP)/Contents/Info.plist" "$(RUNTIME_ROOT)/Contents/"
	plutil -remove CFBundleIconFile "$(RUNTIME_ROOT)/Contents/Info.plist"
ifneq ($(DISTRO_START),)
	plutil -replace CFBundleExecutable -string "$(DISTRO)" "$(RUNTIME_ROOT)/Contents/Info.plist"
	$(CC) -Os -DWIRED_BINARY='"$(notdir $(ENGINE_BIN))"' -DSTART_APP='"$(DISTRO_START)"' \
	  distros/common/launch_macos.c -o "$(RUNTIME_BIN)/$(DISTRO)"
endif
	@set -e; for lib in "$(RUNTIME_BIN)"/*.dylib; do \
	  codesign --force --options runtime --sign "$(CODESIGN_IDENTITY)" "$$lib"; \
	done
ifneq ($(DISTRO_START),)
	codesign --force --options runtime --entitlements distros/common/packaging/macos/wired.entitlements \
	  --sign "$(CODESIGN_IDENTITY)" "$(RUNTIME_BIN)/$(notdir $(ENGINE_BIN))"
	codesign --force --options runtime --sign "$(CODESIGN_IDENTITY)" "$(RUNTIME_ROOT)"
else
	# Wired itself is CFBundleExecutable. Signing the bundle replaces its signature.
	codesign --force --options runtime --entitlements distros/common/packaging/macos/wired.entitlements \
	  --sign "$(CODESIGN_IDENTITY)" "$(RUNTIME_ROOT)"
endif
	codesign --verify --deep --strict "$(RUNTIME_ROOT)"
else ifdef IS_WINDOWS
	@for dll in $(SYSTEM_LIBS); do cp "$$dll" "$(RUNTIME_BIN)/" || exit 1; done
	printf '%s\r\n' '@echo off' 'cd /d "%~dp0"' '"$(notdir $(ENGINE_BIN))" $(START_ARGS) %*' >"$(RUNTIME_ROOT)/$(DISTRO).cmd"
else
	printf '%s\n' '#!/bin/sh' 'cd "$$(dirname "$$0")" || exit 1' \
	  'exec "./$(notdir $(ENGINE_BIN))" $(START_ARGS) "$$@"' >"$(RUNTIME_ROOT)/$(DISTRO)"
	chmod +x "$(RUNTIME_ROOT)/$(DISTRO)"
endif

_archive-runtime: _stage-runtime
ifeq ($(UNAME_S),Darwin)
	ditto -c -k --keepParent "$(RUNTIME_ROOT)" "$(RUNTIME_OUT)"
else ifdef IS_WINDOWS
	powershell -Command "Compress-Archive -Path '$(RUNTIME_ROOT)' -DestinationPath '$(RUNTIME_OUT)' -Force"
else
	tar czf "$(RUNTIME_OUT)" -C "$(RUNTIME_STAGE)" "$(notdir $(RUNTIME_ROOT))"
endif
	@test -s "$(RUNTIME_OUT)"
	@echo "$(DISTRO) release ready at $(RUNTIME_OUT)"
