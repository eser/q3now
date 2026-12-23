# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

ifndef WIRED_ROOT_BUILD
.PHONY: clean package build run release launcher
package:
	$(MAKE) -C ../.. dist-q3now
release:
	$(MAKE) -C ../.. release-q3now
launcher:
	$(MAKE) -C ../.. create-launcher
build:
	$(MAKE) -C ../.. build-q3now
run:
	$(MAKE) -C ../.. run-q3now
clean:
	$(MAKE) -C ../.. clean-q3now
else

Q3NOW_BUILD := apps/q3now/build
Q3NOW_DIR := $(Q3NOW_BUILD)/q3now
.PHONY: clean-q3now
clean-q3now: clean-launcher
	rm -rf apps/q3now/build

# Role-split runtime package output. Keep pax21.sw3z as the shared-content
# archive so content-only harnesses and existing installs retain one stable
# identity; client/server VM bytecode lives in distinct role archives.
PAK_STAGING := $(Q3NOW_BUILD)/pak-staging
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

# create-packs — public alias for a fresh deployable role package set.
# Only the post-build submake should evaluate archive and manifest timestamps.
# Parallel prerequisites here can finish before CMake replaces the WASM files.
create-packs: build
	$(SW3Z_BIN) manifest validate $(PAK_MANIFESTS)

package-q3now: $(PAK_MANIFESTS)
	mkdir -p "$(Q3NOW_DIR)"
	cp apps/q3now/app.json $(PAK_OUTPUTS) $(PAK_MANIFESTS) "$(Q3NOW_DIR)/"
	python3 tools/check_app_package.py "$(SW3Z_BIN)" "$(Q3NOW_DIR)"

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

.PHONY: release-q3now clean-launcher create-launcher _wails-build run-launcher \
        copy-libs copy-build copy-packs copy-all bundle-codesign bundle-dmg \
        bundle-tar bundle-zip bundle-docker

# DMG packaging (macOS only)
DMG_NAME    := $(APP_NAME)-$(VERSION)-$(UNAME_M)
DMG_STAGING := $(Q3NOW_BUILD)/dmg-staging
DMG_OUT     := $(Q3NOW_BUILD)/$(DMG_NAME).dmg

# tar.gz packaging (Linux)
TAR_NAME    := $(APP_NAME)-$(VERSION)-linux-$(UNAME_M)
TAR_STAGING := $(Q3NOW_BUILD)/tar-staging
TAR_OUT     := $(Q3NOW_BUILD)/$(TAR_NAME).tar.gz

# zip packaging (Windows)
ZIP_NAME    := $(APP_NAME)-$(VERSION)-windows-x86_64
ZIP_STAGING := $(Q3NOW_BUILD)/zip-staging
ZIP_OUT     := $(Q3NOW_BUILD)/$(ZIP_NAME).zip

# Launcher (Go/Wails)
LAUNCHER_DIR := distros/q3now/launcher
ifeq ($(UNAME_S),Darwin)
  LAUNCHER_BIN     := $(LAUNCHER_DIR)/build/bin/q3now.app/Contents/MacOS/q3now-launcher
  # Self-contained launcher build dir layout (post create-launcher).
  # paths.GameBinaryPath() = filepath.Dir(os.Executable())/<engine name>;
  # the launcher binary lives in Contents/MacOS/ so the engine binary
  # colocates there. Game modules + paks go under Contents/Resources/base
  # because post-engine-Phase-1 the basegame scan reaches only the resource
  # path on macOS (mirrors the Q3DATADIR collapse for the install layout).
  # Bundle name is the GAME (q3now) per Wired-vs-game branding boundary —
  # the engine binaries (wired.x64, wired_<api>_<arch>.dylib) live INSIDE the
  # game's .app wrapper. Wails emits this bundle name from distros/q3now/launcher/wails.json
  # ("name": "q3now"); align consumer paths here so Linux / Windows / macOS
  # all key off the same launcher artifact.
  LAUNCHER_DSTBIN  := $(LAUNCHER_DIR)/build/bin/q3now.app/Contents/MacOS
  LAUNCHER_DSTDATA := $(LAUNCHER_DIR)/build/bin/q3now.app/Contents/Resources/base
else ifdef IS_WINDOWS
  LAUNCHER_BIN     := $(LAUNCHER_DIR)/build/bin/q3now-launcher.exe
  LAUNCHER_DSTBIN  := $(LAUNCHER_DIR)/build/bin
  LAUNCHER_DSTDATA := $(LAUNCHER_DIR)/build/bin/base
else
  LAUNCHER_BIN     := $(LAUNCHER_DIR)/build/bin/q3now-launcher
  LAUNCHER_DSTBIN  := $(LAUNCHER_DIR)/build/bin
  LAUNCHER_DSTDATA := $(LAUNCHER_DIR)/build/bin/base
endif
WAILS_TAGS   ?=

# clean-launcher: nuke wails build output. Preserves frontend/node_modules
# and Go module cache (rebuilding those takes minutes).
clean-launcher:
	rm -rf $(LAUNCHER_DIR)/build/bin

# ── create-launcher ──────────────────────────────────────────────────────────
# Builds the Go/Wails launcher AND populates its build directory with the
# engine, ded server, renderer/dependency libs, game modules, and q3now pack.
#
# After this target the launcher build dir is a self-contained mini-install:
# running distros/q3now/launcher/build/bin/q3now-launcher{,.exe,.app/Contents/MacOS/...}
# works without copy-build / Q3DIR. The structural assumption in
# distros/q3now/launcher/internal/config/paths.go (engine binary lives next to launcher
# binary) holds on every platform.
#
# Requires: go, node, wails CLI for the launcher; cmake for the engine.

create-launcher: build create-packs _wails-build
	$(call install_engine,$(LAUNCHER_DSTBIN),$(LAUNCHER_DSTDATA))
	$(call install_libs,$(LAUNCHER_DSTBIN))
	$(call install_pack,$(LAUNCHER_DSTDATA))
	@echo "==> Launcher ready (self-contained): $(LAUNCHER_BIN)"

# _wails-build: internal step. Runs wails build and asserts the output exists
# before downstream _install-* helpers populate the build dir. Split from
# create-launcher's recipe so the helpers can run as ordered prerequisites.
_wails-build:
	@echo "==> Building launcher (wails)..."
	cd $(LAUNCHER_DIR) && PATH="$$HOME/go/bin:$$PATH" wails build \
	  $(WAILS_TAGS) -ldflags "-X main.version=$(VERSION) -X github.com/eser/q3now/distros/q3now/launcher/internal/config.channelSuffix=$(CHANNEL_SUFFIX)"
	@test -f "$(LAUNCHER_BIN)" || { \
	  echo "ERROR: wails build did not produce $(LAUNCHER_BIN)"; \
	  exit 1; }

# ══════════════════════════════════════════════════════════════════════════════
# COPY TARGETS — assemble .app at Q3DIR
# ══════════════════════════════════════════════════════════════════════════════

# ── Shared copy logic ────────────────────────────────────────────────────────
# Match VM_LoadDll and cmake/basegame.cmake, including the architecture separator.
_GAME_MODULE_ARCH := $(GAME_ARCH)
ifdef IS_WINDOWS
  ifneq ($(filter arm64 ARM64 aarch64,$(UNAME_M)),)
    _GAME_MODULE_ARCH := arm64
  else ifneq ($(filter arm% ARM%,$(UNAME_M)),)
    _GAME_MODULE_ARCH := arm32
  else ifneq ($(filter i%86 x86,$(UNAME_M)),)
    _GAME_MODULE_ARCH := x86
  endif
else ifneq ($(filter i%86 x86,$(UNAME_M)),)
  _GAME_MODULE_ARCH := i386
else ifneq ($(filter arm64 aarch64,$(UNAME_M)),)
  _GAME_MODULE_ARCH := $(if $(filter Darwin,$(UNAME_S)),arm64,aarch64)
else ifneq ($(filter arm%,$(UNAME_M)),)
  _GAME_MODULE_ARCH := arm
else ifeq ($(_GAME_MODULE_ARCH),)
  _GAME_MODULE_ARCH := $(UNAME_M)
endif
_GAME_MODULE_EXT := _$(_GAME_MODULE_ARCH).$(SYSTEM_EXT)

# ── Install helpers (parameterized via $(call ...) macros) ───────────────────
# These four helpers are invoked from create-launcher / copy-build / copy-libs
# / copy-packs.  Same engine artifacts can land in Q3DIR (production install)
# or distros/q3now/launcher/build/bin/ (self-contained launcher dev dir) without
# duplicating the copy logic.
#
# Why macros, not phony targets: phony targets dedup per Make invocation, so
# `make run-launcher` (which depends on both create-launcher and copy-build)
# would build _install-engine ONCE, with whichever caller's target-specific
# vars were resolved first — silently skipping the other caller's install.
# Macros expand inline at the call site with explicit args, no dedup.
#
# Across all four callers, _BDIR/_CFG/_APP/_DED were invariant globals
# (BUILD_DIR/BUILD_CFG/BUILT_APP/BUILT_DED); only _DSTBIN/_DSTDATA varied.
# The macros take only the varying values as arguments and reference the
# rest of the globals directly.

# install_engine($(1)=dstbin, $(2)=dstdata) — copies engine + ded binaries and
# game modules from the linker output. The macOS installed headless binary
# drops the architecture suffix.
define install_engine
	@echo "==> Installing engine + game modules into $(1) ..."
	@mkdir -p "$(1)" "$(2)"
	cp "$(ENGINE_BIN)" "$(1)/$(INSTALLED_ENGINE)"
	@test -f "$(BUILT_DED)" && cp "$(BUILT_DED)" "$(1)/$(INSTALLED_HEADLESS)" || true
	cp "$(MODULE_DIR)/gamecl$(_GAME_MODULE_EXT)"  "$(2)/"
	cp "$(MODULE_DIR)/gamesv$(_GAME_MODULE_EXT)" "$(2)/"
	$(call install_sentry_handler,$(1))
endef

# install_app_skeleton — installs the launcher binary into Q3DIR.  macOS
# rsyncs the engine .app skeleton (Contents/Info.plist, Resources/, etc.)
# and overlays the launcher binary, rewriting CFBundleExecutable so
# double-click runs the launcher.  Windows copies the launcher .exe into
# Q3DIR.  Linux is a no-op — Q3DIR-installed launcher isn't part of the
# Linux flow; users run distros/q3now/launcher/build/bin/q3now-launcher directly.
ifeq ($(UNAME_S),Darwin)
define install_app_skeleton
	@echo "==> Installing .app skeleton to $(Q3DIR) ..."
	@# --delete purges stale skeleton files, but the install dir also holds
	@# artifacts OTHER targets own — renderer/dependency dylibs (copy-libs),
	@# the q3now pack under Resources/base (copy-packs), and the launcher
	@# binary. Runtime gates may also leave a noncanonical MacOS/base tree or
	@# JSONL diagnostics in the CMake app; hide those on the sender only so
	@# --delete removes stale copies from a reused release destination.
	@# Without the owner excludes, a standalone `make copy-build` silently
	@# stripped separately-installed artifacts and left an unbootable bundle.
	mkdir -p "$(Q3DIR)"
	rsync -a --checksum --delete \
	  --exclude='/Contents/MacOS/$(INSTALLED_ENGINE)' \
	  --exclude='/Contents/MacOS/$(INSTALLED_HEADLESS)' \
	  --filter='H /Contents/MacOS/$(CMAKE_APP_NAME)-headless$(BINEXT)' \
	  --filter='H /Contents/MacOS/base/' \
	  --filter='H /Contents/MacOS/*.jsonl' \
	  --exclude='libSDL3*' --exclude='libMoltenVK*' --exclude='libcrypto*' \
	  --exclude='$(CMAKE_APP_NAME)_*$(RENDEXT).dylib' \
	  --exclude='Resources/base/' \
	  --exclude='q3now-launcher' \
	  --exclude='sentry-crash' \
	  "$(BUILT_APP)/" "$(Q3DIR)/"
	@# sentry-crash — the out-of-process crash handler. Built only when
	@# USE_SENTRY_CRASH=ON, and it lands under the sentry-native build dir rather
	@# than in the app skeleton, so it needs the same own-then-restore treatment
	@# as the launcher below. Without the --exclude above, --delete removed it on
	@# every copy; the engine then logged "handler not found" and fell back to the
	@# platform handler. That fallback is soft by design, which is precisely why
	@# the missing file would otherwise go unnoticed.
	$(call install_sentry_handler,$(Q3DIR)/Contents/MacOS)
	@test ! -e "$(Q3DIR)/Contents/MacOS/base" || { \
	  echo "ERROR: runtime base directory leaked into release MacOS staging"; exit 1; }
	@set -- "$(Q3DIR)"/Contents/MacOS/*.jsonl; [ ! -e "$$1" ] || { \
	  echo "ERROR: runtime JSONL diagnostic leaked into release MacOS staging: $$1"; exit 1; }
	@# CFBundleExecutable must point at something that exists: the launcher
	@# when present, the engine binary otherwise — the old unconditional
	@# rewrite left a clean-clone bundle pointing at a missing launcher.
	@if test -f "$(LAUNCHER_BIN)"; then \
	  cp "$(LAUNCHER_BIN)" "$(Q3DIR)/Contents/MacOS/q3now-launcher"; \
	  /usr/libexec/PlistBuddy -c "Set :CFBundleExecutable q3now-launcher" \
	    "$(Q3DIR)/Contents/Info.plist"; \
	elif test -f "$(Q3DIR)/Contents/MacOS/q3now-launcher"; then \
	  echo "  NOTE: launcher not rebuilt — keeping installed copy"; \
	  /usr/libexec/PlistBuddy -c "Set :CFBundleExecutable q3now-launcher" \
	    "$(Q3DIR)/Contents/Info.plist"; \
	else \
	  echo "  NOTE: launcher not built (run make create-launcher) — bundle opens the engine"; \
	  /usr/libexec/PlistBuddy -c "Set :CFBundleExecutable $(CMAKE_APP_NAME)$(BINEXT)" \
	    "$(Q3DIR)/Contents/Info.plist"; \
	fi
endef
else ifdef IS_WINDOWS
define install_app_skeleton
	@mkdir -p "$(Q3DIR)"
	@test -f "$(LAUNCHER_BIN)" && \
	  cp "$(LAUNCHER_BIN)" "$(Q3DIR)/q3now-launcher.exe" || \
	  echo "  NOTE: launcher not built (run make create-launcher)"
endef
else
define install_app_skeleton
	@true
endef
endif

# install_pack($(1)=dstdata) — copies the role-split package set into $(1).
define install_pack
	@echo "==> Installing role-split q3now packages into $(1) ..."
	@mkdir -p "$(1)"
	cp $(PAK_OUTPUTS) "$(1)/"
	cp $(PAK_MANIFESTS) "$(1)/"
endef

# ── copy-build ───────────────────────────────────────────────────────────────
# Build Release engine, install engine + game modules into Q3DIR. On macOS
# also rsyncs the .app skeleton; on Windows also copies the launcher .exe.
# (The launcher binary is sourced from $(LAUNCHER_BIN), produced earlier by
# make create-launcher.)

# Private macOS staging only. Never collect arbitrary files from the cache.
ifeq ($(UNAME_S),Darwin)
.PHONY: stage-character-patches
stage-character-patches:
	@test -n "$(WIRED_CHARACTER_PATCH_DIR)" || exit 1
	@set -eu; dest="$(Q3DIR)/Contents/Resources/patches"; \
	  for actor in visor bastion; do \
	    table="$(LAUNCHER_DIR)/internal/pipeline/$${actor}_targets.go"; \
	    name=$$(awk '/^const .*DeltaName = / {print $$4}' "$$table" | tr -d '"'); \
	    hash=$$(awk '/^const .*DeltaSHA256 = / {print $$4}' "$$table" | tr -d '"'); \
	    test -n "$$name" && test -n "$$hash" || exit 1; \
	    (cd "$(WIRED_CHARACTER_PATCH_DIR)" && printf '%s  %s\n' "$$hash" "$$name" | shasum -a 256 -c -); \
	    mkdir -p "$$dest"; \
	    cp "$(WIRED_CHARACTER_PATCH_DIR)/$$name" "$$dest/$$name"; \
	  done
endif

# Parallel releases must finish Wails before copying the launcher.
ifneq ($(filter release release-q3now run-launcher,$(MAKECMDGOALS)),)
copy-build: create-launcher
endif
copy-build: build
	$(call install_app_skeleton)
ifeq ($(UNAME_S),Darwin)
ifneq ($(strip $(WIRED_CHARACTER_PATCH_DIR)),)
	$(MAKE) stage-character-patches Q3DIR="$(Q3DIR)"
endif
endif
	$(call install_engine,$(Q3BINDIR),$(Q3DATADIR))
ifeq ($(UNAME_S),Darwin)
	$(call install_libs,$(Q3BINDIR))

# Never replace just one side of GetRefAPI. Order install_name_tool after
# the client copy even when copy-all runs under parallel make.
copy-libs: copy-build
else
copy-libs: build
	$(call install_libs,$(Q3BINDIR))
endif

# ── copy-packs ────────────────────────────────────────────────────────────────
# Copies the q3now pack into Q3DATADIR. Removes stale format.

ifeq ($(WITH_CANVASPROBE),1)
copy-packs: package-canvasprobe
endif
copy-packs: create-packs
	$(call install_pack,$(Q3DATADIR))
ifeq ($(WITH_CANVASPROBE),1)
	mkdir -p "$(dir $(Q3DATADIR))apps/canvasprobe"
	cp "$(CANVASPROBE_ARCHIVE)" "$(CANVASPROBE_ARCHIVE).manifest.json" "$(dir $(Q3DATADIR))apps/canvasprobe/"
endif

# ── Composite helpers ────────────────────────────────────────────────────────

copy-all:       copy-build copy-libs copy-packs

# ══════════════════════════════════════════════════════════════════════════════
# BUNDLING TARGETS — codesign, package for distribution
# ══════════════════════════════════════════════════════════════════════════════

# ── bundle-codesign ──────────────────────────────────────────────────────────
# Code signs the fully assembled .app bundle (macOS only).
# Ad-hoc by default; set CODESIGN_IDENTITY for distribution signing.
# Depends on copy-all so the bundle it seals is the freshly-deployed one —
# standalone invocations used to sign whatever happened to be installed.

bundle-codesign: copy-all
ifeq ($(UNAME_S),Darwin)
	@echo "==> Code signing..."
	@for dylib in "$(Q3DIR)/Contents/MacOS/"*.dylib \
	              "$(Q3DATADIR)/"*$(_GAME_MODULE_EXT); do \
	  [ -f "$$dylib" ] && codesign --force --options runtime --sign "$(CODESIGN_IDENTITY)" "$$dylib" 2>/dev/null; \
	done
	codesign --force --options runtime --entitlements distros/common/packaging/macos/wired.entitlements \
	  --sign "$(CODESIGN_IDENTITY)" "$(Q3DIR)/Contents/MacOS/$(CMAKE_APP_NAME)$(BINEXT)"
	codesign --force --options runtime \
	  --sign "$(CODESIGN_IDENTITY)" "$(Q3DIR)/Contents/MacOS/q3now-launcher"
	@test -f "$(Q3DIR)/Contents/MacOS/$(CMAKE_APP_NAME)-headless" && \
	  codesign --force --options runtime --entitlements distros/common/packaging/macos/wired.entitlements \
	  --sign "$(CODESIGN_IDENTITY)" "$(Q3DIR)/Contents/MacOS/$(CMAKE_APP_NAME)-headless" || true
	@# Sign the bundle as a whole (--deep re-signs all subcomponents).
	@# Non-code data (.sw3z) lives in Contents/Resources/, not Contents/MacOS/,
	@# so codesign handles the bundle cleanly.
	codesign --force --deep --options runtime --entitlements distros/common/packaging/macos/wired.entitlements \
	  --sign "$(CODESIGN_IDENTITY)" "$(Q3DIR)"
else
	@echo "bundle-codesign: macOS only, skipping"
endif

# ── bundle-dmg ───────────────────────────────────────────────────────────────
# Creates a styled, version-stamped DMG with background + drag-to-Applications.

# The recursive release invocation already assembled and signed the app.
ifneq ($(Q3NOW_SIGNED),1)
bundle-dmg: bundle-codesign
endif
bundle-dmg:
ifeq ($(UNAME_S),Darwin)
	@echo "==> Creating $(DMG_NAME).dmg..."
	rm -rf $(DMG_STAGING) "$(DMG_OUT)"
	mkdir -p $(DMG_STAGING)
	cp -R "$(Q3DIR)" "$(DMG_STAGING)/"
	chmod -R u+w "$(DMG_STAGING)/$(APP_NAME).app/"
	xattr -cr "$(DMG_STAGING)/$(APP_NAME).app/"
	distros/q3now/packaging/macos/create-styled-dmg.sh "$(DMG_STAGING)" distros/q3now/packaging/macos/dmg-background.png "$(DMG_OUT)" "$(APP_NAME)"
	rm -rf $(DMG_STAGING)
	@echo "==> $(DMG_OUT) ready ($$(du -h "$(DMG_OUT)" | cut -f1))"
else
	@echo "DMG creation requires macOS"
endif

# ── bundle-tar ───────────────────────────────────────────────────────────────
# Creates a version-stamped tar.gz for Linux distribution.

bundle-tar:
ifeq ($(UNAME_S),Linux)
	@echo "==> Creating $(TAR_NAME).tar.gz..."
	rm -rf $(TAR_STAGING) "$(TAR_OUT)"
	mkdir -p $(TAR_STAGING)/base
	cp "$(Q3DIR)/$(CMAKE_APP_NAME)$(BINEXT)" "$(TAR_STAGING)/"
	@test -f "$(Q3DIR)/$(CMAKE_APP_NAME)-headless$(BINEXT)" && \
	  cp "$(Q3DIR)/$(CMAKE_APP_NAME)-headless$(BINEXT)" "$(TAR_STAGING)/" || true
	cp "$(LAUNCHER_BIN)" "$(TAR_STAGING)/q3now-launcher"
	cp $(SYSTEM_RENDERERS) "$(TAR_STAGING)/"
	cp -R "$(Q3DATADIR)/." "$(TAR_STAGING)/base/"
	cp README.md LICENSE THIRD_PARTY_LICENSES.md "$(TAR_STAGING)/"
	cp -R LICENSES "$(TAR_STAGING)/LICENSES"
	tar czf "$(TAR_OUT)" -C $(TAR_STAGING) .
	rm -rf $(TAR_STAGING)
	@echo "==> $(TAR_OUT) ready ($$(du -h "$(TAR_OUT)" | cut -f1))"
else
	@echo "tar packaging is for Linux — use 'make bundle-dmg' on macOS"
endif

# ── bundle-zip ──────────────────────────────────────────────────────────
# Creates a version-stamped zip for Windows distribution.

bundle-zip:
ifdef IS_WINDOWS
	@echo "==> Creating $(ZIP_NAME).zip..."
	rm -rf $(ZIP_STAGING) "$(ZIP_OUT)"
	mkdir -p $(ZIP_STAGING)/base
	cp "$(Q3DIR)/$(CMAKE_APP_NAME)$(BINEXT)$(EXEEXT)" "$(ZIP_STAGING)/"
	@test -f "$(Q3DIR)/$(CMAKE_APP_NAME)-headless$(BINEXT)$(EXEEXT)" && \
	  cp "$(Q3DIR)/$(CMAKE_APP_NAME)-headless$(BINEXT)$(EXEEXT)" "$(ZIP_STAGING)/" || true
	cp "$(Q3DIR)/q3now-launcher.exe" "$(ZIP_STAGING)/"
	@for dll in "$(Q3DIR)/$(CMAKE_APP_NAME)_opengl$(RENDEXT).dll" \
	            "$(Q3DIR)/$(CMAKE_APP_NAME)_vulkan$(RENDEXT).dll"; do \
	  [ -f "$$dll" ] && cp "$$dll" "$(ZIP_STAGING)/" || true; \
	done
	cp -R "$(Q3DATADIR)/." "$(ZIP_STAGING)/base/"
	cp README.md LICENSE THIRD_PARTY_LICENSES.md "$(ZIP_STAGING)/"
	cp -R LICENSES "$(ZIP_STAGING)/LICENSES"
	cd $(ZIP_STAGING) && powershell -Command "Compress-Archive -Path '*' -DestinationPath '$(CURDIR)/$(ZIP_OUT)' -Force"
	rm -rf $(ZIP_STAGING)
	@echo "==> $(ZIP_OUT) ready"
else
	@echo "zip packaging is for Windows — use 'make bundle-dmg' on macOS or 'make bundle-tar' on Linux"
endif

# ── bundle-docker ────────────────────────────────────────────────────────
# Builds a Docker image for the headless server (Linux x86_64).

DOCKER_IMAGE ?= eserozvataf/q3now
DOCKER_TAG   ?= $(VERSION)

bundle-docker:
	docker build -t "$(DOCKER_IMAGE):$(DOCKER_TAG)" -t "$(DOCKER_IMAGE):latest" .
	@echo "==> Docker image ready: $(DOCKER_IMAGE):$(DOCKER_TAG)"

# ── run-launcher ─────────────────────────────────────────────────────────────
# Build launcher + engine + paks, assemble .app, codesign, open launcher.

run-launcher: create-launcher copy-all bundle-codesign
ifeq ($(UNAME_S),Darwin)
	open "$(Q3DIR)"
else
	"$(Q3DIR)/q3now-launcher$(EXEEXT)"
endif

# ── release ──────────────────────────────────────────────────────────────────
# Verify outputs, build launcher + engine + paks, assemble .app, codesign,
# package DMG (macOS) or tar.gz (Linux).

release-q3now: check create-launcher copy-all bundle-codesign
ifeq ($(UNAME_S),Darwin)
	$(MAKE) bundle-dmg VERSION="$(VERSION)" SOURCE_VERSION="$(SOURCE_VERSION)" BUILD_DATE_ISO="$(BUILD_DATE_ISO)" Q3NOW_SIGNED=1
	@test -f "$(DMG_OUT)" || { echo "ERROR: expected release artifact missing: $(DMG_OUT)"; exit 1; }
else ifdef IS_WINDOWS
	$(MAKE) bundle-zip VERSION="$(VERSION)" SOURCE_VERSION="$(SOURCE_VERSION)" BUILD_DATE_ISO="$(BUILD_DATE_ISO)"
	@test -f "$(ZIP_OUT)" || { echo "ERROR: expected release artifact missing: $(ZIP_OUT)"; exit 1; }
else
	$(MAKE) bundle-tar VERSION="$(VERSION)" SOURCE_VERSION="$(SOURCE_VERSION)" BUILD_DATE_ISO="$(BUILD_DATE_ISO)"
	@test -f "$(TAR_OUT)" || { echo "ERROR: expected release artifact missing: $(TAR_OUT)"; exit 1; }
endif
	@echo ""
	@echo "  ┌─────────────────────────────────────┐"
	@echo "  │  q3now release ready                 │"
	@echo "  ├─────────────────────────────────────┤"
ifeq ($(UNAME_S),Darwin)
	@echo "  │  DMG: $(DMG_OUT)"
	@echo "  │  Size: $$(du -h "$(DMG_OUT)" | cut -f1)"
else ifdef IS_WINDOWS
	@echo "  │  ZIP: $(ZIP_OUT)"
else
	@echo "  │  TAR: $(TAR_OUT)"
	@echo "  │  Size: $$(du -h "$(TAR_OUT)" | cut -f1)"
endif
	@echo "  └─────────────────────────────────────┘"

endif
