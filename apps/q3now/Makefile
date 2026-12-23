# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

ifndef WIRED_ROOT_BUILD
.PHONY: package build run
package:
	$(MAKE) -C ../.. dist-q3now
build:
	$(MAKE) -C ../.. build-q3now
run:
	$(MAKE) -C ../.. run-q3now
else

# Role-split runtime package output. Keep pax21.sw3z as the shared-content
# archive so content-only harnesses and existing installs retain one stable
# identity; client/server VM bytecode lives in distinct role archives.
PAK_STAGING := $(BUILD_DIR)/pak-staging
PAK_SHARED_STAGING := $(PAK_STAGING)/shared
PAK_CLIENT_STAGING := $(PAK_STAGING)/client
PAK_SERVER_STAGING := $(PAK_STAGING)/server
PAK_OUT := $(BUILD_DIR)/base/pax21.sw3z
PAK_CLIENT_OUT := $(BUILD_DIR)/base/pax21-client.sw3z
PAK_SERVER_OUT := $(BUILD_DIR)/base/pax21-server.sw3z
PAK_OUTPUTS := $(PAK_OUT) $(PAK_CLIENT_OUT) $(PAK_SERVER_OUT)
PAK_MANIFEST := $(PAK_OUT).manifest.json
PAK_CLIENT_MANIFEST := $(PAK_CLIENT_OUT).manifest.json
PAK_SERVER_MANIFEST := $(PAK_SERVER_OUT).manifest.json
PAK_MANIFESTS := $(PAK_MANIFEST) $(PAK_CLIENT_MANIFEST) $(PAK_SERVER_MANIFEST)

.PHONY: package-q3now build-q3now dist-q3now
ifdef WIRED_PREBUILT
build-q3now:
	@test -f "$(PAK_CLIENT_VM)" && test -f "$(PAK_SERVER_VM)"
else
build-q3now: configure
	$(CMAKE_BUILD) --target gamecl_wasm gamesv_wasm
endif

# Evaluate archive timestamps after CMake has refreshed both VM outputs.
dist-q3now: build-q3now
	$(MAKE) package-q3now

PAK_CLIENT_VM := $(MODULE_DIR)/vm/gamecl.wasm
PAK_SERVER_VM := $(MODULE_DIR)/vm/gamesv.wasm
PAK_VM_MODULES := $(PAK_CLIENT_VM) $(PAK_SERVER_VM)
Q3NOW_CONTENT := apps/q3now/content
PAK_CONTENT_SRC = $(shell find $(Q3NOW_CONTENT) ! -name .DS_Store 2>/dev/null)

# Each deployable archive is a file target keyed on exactly the content it owns.
# Shared-data edits do not churn VM archives; a client VM edit cannot churn the
# server archive (and vice versa). Make de-duplicates these targets across
# the manifest prerequisites so one invocation never repacks a role twice.
$(PAK_OUT): Makefile apps/q3now/Makefile apps/q3now/app.json $(WIRED_RESOURCES) $(PAK_CONTENT_SRC) $(SW3Z_BIN)
	@echo "==> Staging shared pak contents..."
	rm -rf $(PAK_SHARED_STAGING)
	mkdir -p $(PAK_SHARED_STAGING) $(BUILD_DIR)/base
	cp -R resources/. $(Q3NOW_CONTENT)/. $(PAK_SHARED_STAGING)/
	cp apps/q3now/app.json $(PAK_SHARED_STAGING)/app.json
	@echo "==> Stamping version..."
	echo "$(APP_NAME) $(SOURCE_VERSION) ($(BUILD_DATE_ISO))" > $(PAK_SHARED_STAGING)/description.txt
	@echo "==> Creating $(PAK_OUT)..."
	$(SW3Z_BIN) a -x "**/.DS_Store" -x ".DS_Store" "$(PAK_OUT)" $(PAK_SHARED_STAGING)
	@echo "==> $(PAK_OUT) ready"

$(PAK_CLIENT_OUT): Makefile apps/q3now/Makefile $(PAK_CLIENT_VM) $(SW3Z_BIN)
	@echo "==> Staging client-role pak contents..."
	rm -rf $(PAK_CLIENT_STAGING)
	mkdir -p $(PAK_CLIENT_STAGING)/vm $(BUILD_DIR)/base
	cp $(PAK_CLIENT_VM) $(PAK_CLIENT_STAGING)/vm/
	$(SW3Z_BIN) a "$(PAK_CLIENT_OUT)" $(PAK_CLIENT_STAGING)
	@echo "==> $(PAK_CLIENT_OUT) ready"

$(PAK_SERVER_OUT): Makefile apps/q3now/Makefile $(PAK_SERVER_VM) $(SW3Z_BIN)
	@echo "==> Staging server-role pak contents..."
	rm -rf $(PAK_SERVER_STAGING)
	mkdir -p $(PAK_SERVER_STAGING)/vm $(BUILD_DIR)/base
	cp $(PAK_SERVER_VM) $(PAK_SERVER_STAGING)/vm/
	$(SW3Z_BIN) a "$(PAK_SERVER_OUT)" $(PAK_SERVER_STAGING)
	@echo "==> $(PAK_SERVER_OUT) ready"

# Sidecar lifecycle manifest. It inventories the exact staging working set and
# is validated by the same package used by the launcher. Keeping it beside the
# archive lets install/update/remove be planned before opening the archive.
$(PAK_MANIFEST): $(PAK_OUT) $(SW3Z_BIN)
	$(SW3Z_BIN) manifest create \
		--id q3now.content.core \
		--version "$(SOURCE_VERSION)" \
		--owner q3now \
		--role shared \
		--os any --arch any --abi wired-content-v1 \
		--provides q3now.content \
		--file "pax21.sw3z=$(PAK_OUT)" \
		--out "$(PAK_MANIFEST)"
	$(SW3Z_BIN) manifest validate "$(PAK_MANIFEST)"

$(PAK_CLIENT_MANIFEST): $(PAK_CLIENT_OUT) $(SW3Z_BIN)
	$(SW3Z_BIN) manifest create \
		--id q3now.content.client \
		--version "$(SOURCE_VERSION)" \
		--owner q3now \
		--role client \
		--os any --arch any --abi wired-content-v1 \
		--depends q3now.content.core \
		--provides q3now.vm.client \
		--file "pax21-client.sw3z=$(PAK_CLIENT_OUT)" \
		--out "$(PAK_CLIENT_MANIFEST)"

$(PAK_SERVER_MANIFEST): $(PAK_SERVER_OUT) $(SW3Z_BIN)
	$(SW3Z_BIN) manifest create \
		--id q3now.content.server \
		--version "$(SOURCE_VERSION)" \
		--owner q3now \
		--role server \
		--os any --arch any --abi wired-content-v1 \
		--depends q3now.content.core \
		--provides q3now.vm.server \
		--file "pax21-server.sw3z=$(PAK_SERVER_OUT)" \
		--out "$(PAK_SERVER_MANIFEST)"

# create-packs — public alias for a fresh deployable role package set.
# Only the post-build submake should evaluate archive and manifest timestamps.
# Parallel prerequisites here can finish before CMake replaces the WASM files.
create-packs: build
	$(SW3Z_BIN) manifest validate $(PAK_MANIFESTS)

package-q3now: $(PAK_MANIFESTS)
	mkdir -p "$(APP_ROOT)/q3now"
	cp apps/q3now/app.json $(PAK_OUTPUTS) $(PAK_MANIFESTS) "$(APP_ROOT)/q3now/"
	python3 tools/check_app_package.py "$(SW3Z_BIN)" "$(APP_ROOT)/q3now"

# DEV controls Release vs Debug through BUILD_CFG while every output remains
# under the single BUILD_DIR. copy-all picks up the active configuration.
#
# macOS runs through bundle-codesign (which itself depends on copy-all): the
# ARM64 JIT and the VM interpreter need the allow-jit entitlement, and the
# PlistBuddy rewrite in copy-build invalidates any earlier bundle seal — so
# an unsigned run-game was launching a broken-signature bundle every time.
ifeq ($(UNAME_S),Darwin)
_RUN_GAME_DEP := bundle-codesign
else
_RUN_GAME_DEP := copy-all
endif

# VM mode: 0=native dylibs (default), 1=WASM AOT modules with sv_pure
ifeq ($(VM),1)
_RUN_VM_ARGS := +set sv_pure 1 +set vm_game 2 +set vm_cgame 2
else
_RUN_VM_ARGS := +set sv_pure 0 +set vm_game 0 +set vm_cgame 0
endif

# Compose command-line arguments.  Every run-q3now consumer, including test
# harnesses that append +map or +exec through MAP/EXTRA_ARGS, must establish
# the window authority first.  Do not rely on archived cvars, desktop probing,
# or a stale mode fallback: those have historically published 640x480.
_RUN_GAME_ARGS := +set r_fullscreen 0 +set r_mode -1 +set r_customwidth 1280 +set r_customheight 720
_RUN_GAME_ARGS += +set cl_startApp q3now $(_RUN_VM_ARGS)
ifeq ($(DEV),1)
_RUN_GAME_ARGS += +set sv_cheats 1
endif
ifneq ($(MAP),)
_RUN_GAME_ARGS += +map $(MAP)
endif
ifneq ($(EXTRA_ARGS),)
_RUN_GAME_ARGS += $(EXTRA_ARGS)
endif

# Copy VM modules into .app when VM=1
_RUN_VM_COPY :=
ifeq ($(VM),1)
_RUN_VM_COPY := _copy-vm
endif

_copy-vm:
ifeq ($(UNAME_S),Darwin)
	@mkdir -p "$(Q3DIR)/Contents/Resources/base/vm"
	@for f in $(MODULE_DIR)/vm/*.wasm $(MODULE_DIR)/vm/*.aot; do \
		[ -f "$$f" ] && cp "$$f" "$(Q3DIR)/Contents/Resources/base/vm/" || true; \
	done
else
	@mkdir -p "$(Q3DIR)/base/vm"
	@for f in $(MODULE_DIR)/vm/*.wasm $(MODULE_DIR)/vm/*.aot; do \
		[ -f "$$f" ] && cp "$$f" "$(Q3DIR)/base/vm/" || true; \
	done
endif

run-q3now: $(_RUN_GAME_DEP) $(_RUN_VM_COPY)
ifeq ($(UNAME_S),Darwin)
	"$(Q3DIR)/Contents/MacOS/$(CMAKE_APP_NAME)$(BINEXT)" $(_RUN_GAME_ARGS)
else
	"$(Q3DIR)/$(CMAKE_APP_NAME)$(BINEXT)$(EXEEXT)" $(_RUN_GAME_ARGS)
endif

endif
