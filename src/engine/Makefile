# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

ifndef WIRED_ROOT_BUILD
.PHONY: package build run
package:
	$(MAKE) -C ../.. package-wired-system
build:
	$(MAKE) -C ../.. build-wired
run:
	$(MAKE) -C ../.. run-shell
else

SYSTEM_ARCHIVE := $(BUILD_DIR)/system/pax01.sw3z
SYSTEM_INSTALL := $(abspath $(BUILD_DIR))/standalone
ifeq ($(UNAME_S),Darwin)
SYSTEM_RESOURCES := $(SYSTEM_INSTALL)/Contents/Resources
SYSTEM_BIN := $(SYSTEM_INSTALL)/Contents/MacOS
MOLTENVK_LIB ?= $(firstword $(wildcard /opt/homebrew/lib/libMoltenVK.dylib /usr/local/lib/libMoltenVK.dylib))
SYSTEM_APIS := vulkan metal opengl
SYSTEM_EXT := dylib
SYSTEM_LIBS := $(MOLTENVK_LIB)
else
SYSTEM_RESOURCES := $(SYSTEM_INSTALL)
SYSTEM_BIN := $(SYSTEM_INSTALL)
SYSTEM_APIS := vulkan opengl
ifdef IS_WINDOWS
SYSTEM_EXT := dll
SYSTEM_LIBS := $(filter-out $(BUILD_DIR)/wired_%,$(wildcard $(BUILD_DIR)/*.dll))
else
SYSTEM_EXT := so
endif
endif
SYSTEM_RENDERERS = $(wildcard $(foreach api,$(SYSTEM_APIS),$(BUILD_DIR)/wired_$(api)$(RENDEXT).$(SYSTEM_EXT)))
define remove_retired_renderers
	@rm -f "$(1)/wired_opengl2$(RENDEXT).$(SYSTEM_EXT)" "$(1)/wired_opengl_legacy$(RENDEXT).$(SYSTEM_EXT)"
endef

.PHONY: package-wired-system standalone-wired run-shell build-wired
build-wired: configure
	$(CMAKE_BUILD) --target wired_runtime

package-wired-system: $(SYSTEM_ARCHIVE)
	@rm -f "$(BUILD_DIR)/system/wired.sw3z"

$(SYSTEM_ARCHIVE): Makefile src/engine/Makefile $(SW3Z_BIN) $(WIRED_RESOURCES) $(shell find src/engine/system ! -name .DS_Store)
	@mkdir -p "$(@D)"
	@set -eu; stage=$$(mktemp -d "$(@D)/stage.XXXXXX"); \
	trap 'rm -rf "$$stage"' EXIT; \
	cp -R assets/runtime/. src/engine/system/. "$$stage/"; \
	mkdir -p "$$stage"/fonts; \
	cp $(FONT_FILES) "$$stage"/fonts/; \
	$(SW3Z_BIN) a -x "**/.DS_Store" -x ".DS_Store" "$@" "$$stage"

standalone-wired: package-wired-system
	@test -x "$(ENGINE_BIN)" && test -n "$(strip $(SYSTEM_RENDERERS))" || { echo "Build the Wired client and renderer first."; exit 1; }
	mkdir -p "$(SYSTEM_BIN)"
	$(call remove_retired_renderers,$(SYSTEM_BIN))
	cp -f "$(ENGINE_BIN)" $(SYSTEM_RENDERERS) $(SYSTEM_LIBS) "$(SYSTEM_BIN)/"
	mkdir -p "$(SYSTEM_RESOURCES)/system"
	@rm -f "$(SYSTEM_RESOURCES)/system/wired.sw3z"
	cp "$(SYSTEM_ARCHIVE)" "$(SYSTEM_RESOURCES)/system/"

run-shell: standalone-wired
	"$(SYSTEM_BIN)/$(notdir $(ENGINE_BIN))" +set fs_installpath "$(SYSTEM_INSTALL)" $(EXTRA_ARGS)


# install_sentry_handler — copies the out-of-process crash daemon next to the
# engine binary. ONE definition for every platform: sentry is the single
# minidump producer everywhere, so "where does the daemon go" must have exactly
# one answer. It previously had two — a copy inside the macOS bundle step and
# nothing at all for Windows and Linux — and the gap went unnoticed because
# Crash_SentryInstall is fail-soft: no daemon means no dumps, quietly.
#
# $(1) is the directory holding the engine binary. The only platform-specific
# part is the ad-hoc signature macOS needs to let the daemon run, applied when
# codesign exists rather than under an ifeq, so this stays a single rule.
define install_sentry_handler
	@if test -f "$(SENTRY_HANDLER_BIN)"; then \
	  cp "$(SENTRY_HANDLER_BIN)" "$(1)/sentry-crash$(EXEEXT)"; \
	  command -v codesign >/dev/null 2>&1 && codesign --force --options runtime \
	    --sign "-" "$(1)/sentry-crash$(EXEEXT)" >/dev/null 2>&1 || true; \
	fi
endef

# install_libs($(1)=dstbin) — copies renderer plug-ins (and macOS third-party
# deps) into $(1).  On macOS, otool -L discovers each binary's exact linked
# library path and rewrites it to @executable_path/ — handles Homebrew
# symlink vs real path mismatches (e.g. /opt/homebrew/opt/sdl3/lib/... vs
# /opt/homebrew/lib/...).
ifeq ($(UNAME_S),Darwin)
define install_libs
	@mkdir -p "$(1)"
	$(call remove_retired_renderers,$(1))
	@echo "==> Installing renderer + dependency dylibs into $(1) ..."
	cp "$(BUILD_DIR)/$(CMAKE_APP_NAME)_opengl$(RENDEXT).dylib" "$(1)/"
	cp "$(BUILD_DIR)/$(CMAKE_APP_NAME)_vulkan$(RENDEXT).dylib" "$(1)/"
	cp "$(BUILD_DIR)/$(CMAKE_APP_NAME)_metal$(RENDEXT).dylib" "$(1)/"
	@# libcrypto is in this list because picoquic's TLS links it: without the
	@# copy+rewrite the shipped bundle references the absolute Homebrew path
	@# and cannot launch on a machine without `brew install openssl@3`.
	@set -e; for LIBNAME in libSDL3 libMoltenVK libcrypto; do \
	  if [ "$$LIBNAME" = libMoltenVK ]; then \
	    DYLIB=$$(find /opt/homebrew/lib /opt/homebrew/opt/*/lib /usr/local/lib \
	      2>/dev/null -name "libMoltenVK.dylib" -not -type l -maxdepth 1 | head -1); \
	  else \
	    DYLIB=$$(otool -L "$(ENGINE_BIN)" | awk -v lib="/$$LIBNAME" 'index($$1,lib) {print $$1; exit}'); \
	    [ -n "$$DYLIB" ] || continue; \
	  fi; \
	  if [ -n "$$DYLIB" ]; then \
	    BASENAME=$$(basename "$$DYLIB"); \
	    echo "  $$LIBNAME: $$DYLIB → $$BASENAME"; \
	    rm -f "$(1)/$$BASENAME"; \
	    cp "$$DYLIB" "$(1)/"; \
	    for BIN in "$(1)/$(CMAKE_APP_NAME)$(BINEXT)" \
	              "$(1)/$(CMAKE_APP_NAME)-headless" \
	              "$(1)/$(CMAKE_APP_NAME)-headless$(BINEXT)" \
	              "$(1)/$(CMAKE_APP_NAME)_opengl$(RENDEXT).dylib" \
	              "$(1)/$(CMAKE_APP_NAME)_vulkan$(RENDEXT).dylib" \
	              "$(1)/$(CMAKE_APP_NAME)_metal$(RENDEXT).dylib"; do \
	      [ -f "$$BIN" ] || continue; \
	      LINKED=$$(otool -L "$$BIN" 2>/dev/null | awk -v lib="/$$LIBNAME" 'index($$1,lib) {print $$1; exit}'); \
	      if [ -n "$$LINKED" ] && [ "$$LINKED" != "@executable_path/$$BASENAME" ]; then \
	        test "$${LINKED##*/}" = "$$BASENAME" || { echo "Conflicting dependency $$LINKED in $$BIN"; exit 1; }; \
	        install_name_tool -change "$$LINKED" "@executable_path/$$BASENAME" "$$BIN"; \
	        echo "    Rewrite: $$LINKED → @executable_path/$$BASENAME (in $$(basename $$BIN))"; \
	      fi; \
	    done; \
	  else \
	    echo "  WARNING: $$LIBNAME not found — run: brew install $$(echo $$LIBNAME | sed 's/lib//' | tr '[:upper:]' '[:lower:]')"; \
	  fi; \
	done
endef
else ifdef IS_WINDOWS
define install_libs
	@mkdir -p "$(1)"
	$(call remove_retired_renderers,$(1))
	@echo "==> Installing renderer DLLs into $(1) ..."
	@for dll in "$(BUILD_DIR)/$(CMAKE_APP_NAME)_opengl$(RENDEXT).dll" \
	            "$(BUILD_DIR)/$(CMAKE_APP_NAME)_vulkan$(RENDEXT).dll"; do \
	  [ -f "$$dll" ] && cp "$$dll" "$(1)/" || true; \
	done
endef
else
define install_libs
	@mkdir -p "$(1)"
	$(call remove_retired_renderers,$(1))
	@echo "==> Installing renderer shared objects into $(1) ..."
	@for so in "$(BUILD_DIR)/$(CMAKE_APP_NAME)_opengl$(RENDEXT).so" \
	           "$(BUILD_DIR)/$(CMAKE_APP_NAME)_vulkan$(RENDEXT).so"; do \
	  [ -f "$$so" ] && cp "$$so" "$(1)/" || true; \
	done
endef
endif

endif
