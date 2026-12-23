# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

ifndef WIRED_ROOT_BUILD
.PHONY: clean package build run
package:
	$(MAKE) -C ../.. _build-and-package-q3now
build:
	$(MAKE) -C ../.. build-q3now
run:
	$(MAKE) -C ../.. run-q3now
clean:
	$(MAKE) -C ../.. clean-q3now
else

Q3NOW_DIR := $(APP_PACKAGES)/q3now
.PHONY: clean-q3now
clean-q3now:
	rm -rf "$(Q3NOW_DIR)" "$(PAK_STAGING)"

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

.PHONY: package-q3now build-q3now _build-and-package-q3now
ifdef WIRED_PREBUILT
build-q3now:
	@test -f "$(PAK_CLIENT_VM)" && test -f "$(PAK_SERVER_VM)"
else
build-q3now: configure
	$(CMAKE_BUILD) --target gamecl_wasm gamesv_wasm
endif

# Evaluate archive timestamps after CMake has refreshed both VM outputs.
_build-and-package-q3now: build-q3now
	$(MAKE) package-q3now

PAK_CLIENT_VM := $(MODULE_DIR)/vm/gamecl.wasm
PAK_SERVER_VM := $(MODULE_DIR)/vm/gamesv.wasm
PAK_VM_MODULES := $(PAK_CLIENT_VM) $(PAK_SERVER_VM)
Q3NOW_CONTENT := apps/q3now/content
PAK_CONTENT_SRC = $(shell find $(Q3NOW_CONTENT) ! -name .DS_Store 2>/dev/null)

# A component clean removes web staging while the engine's adjacent
# base/ archives can still be current. Restore the shared tree on demand.
ifeq ($(wildcard $(PAK_SHARED_STAGING)/app.json),)
.PHONY: restore-q3now-staging
$(PAK_OUT): restore-q3now-staging
endif

# Each deployable archive is a file target keyed on exactly the content it owns.
# Shared-data edits do not churn VM archives; a client VM edit cannot churn the
# server archive (and vice versa). Make de-duplicates these targets across
# the manifest prerequisites so one invocation never repacks a role twice.
$(PAK_OUT): Makefile apps/q3now/Makefile apps/q3now/app.json $(WIRED_RESOURCES) $(PAK_CONTENT_SRC) $(SW3Z_BIN)
	@echo "==> Staging shared pak contents..."
	rm -rf $(PAK_SHARED_STAGING)
	mkdir -p $(PAK_SHARED_STAGING) $(BUILD_DIR)/base
	cp -R assets/runtime/. $(Q3NOW_CONTENT)/. $(PAK_SHARED_STAGING)/
	mkdir -p $(PAK_SHARED_STAGING)/fonts
	cp $(FONT_FILES) $(PAK_SHARED_STAGING)/fonts/
	cp apps/q3now/app.json $(PAK_SHARED_STAGING)/app.json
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

# create-q3now-packs — public alias for a fresh deployable role package set.
# Only the post-build submake should evaluate archive and manifest timestamps.
# Parallel prerequisites here can finish before CMake replaces the WASM files.
create-q3now-packs: build
	$(SW3Z_BIN) manifest validate $(PAK_MANIFESTS)

package-q3now: $(PAK_MANIFESTS)
	mkdir -p "$(Q3NOW_DIR)"
	cp apps/q3now/app.json $(PAK_OUTPUTS) $(PAK_MANIFESTS) "$(Q3NOW_DIR)/"
	python3 tools/check_app_package.py "$(SW3Z_BIN)" "$(Q3NOW_DIR)"

# install_pack($(1)=dstdata) — copies the role-split package set into $(1).
define install_pack
	@echo "==> Installing role-split q3now packages into $(1) ..."
	@mkdir -p "$(1)"
	cp $(PAK_OUTPUTS) "$(1)/"
	cp $(PAK_MANIFESTS) "$(1)/"
endef

endif
