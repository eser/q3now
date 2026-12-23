# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

ifndef WIRED_ROOT_BUILD
.PHONY: package build run
package:
	$(MAKE) -C ../.. package-system
build:
	$(MAKE) -C ../.. build-engine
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

.PHONY: package-system standalone-system run-shell build-engine
build-engine: configure
	$(CMAKE_BUILD) --target wired_runtime

package-system: $(SYSTEM_ARCHIVE)
	@rm -f "$(BUILD_DIR)/system/wired.sw3z"

$(SYSTEM_ARCHIVE): Makefile src/engine/Makefile $(SW3Z_BIN) $(WIRED_RESOURCES) $(shell find src/engine/system ! -name .DS_Store)
	@mkdir -p "$(@D)"
	@set -eu; stage=$$(mktemp -d "$(@D)/stage.XXXXXX"); \
	trap 'rm -rf "$$stage"' EXIT; \
	cp -R assets/runtime/. src/engine/system/. "$$stage/"; \
	mkdir -p "$$stage"/fonts; \
	cp $(FONT_FILES) "$$stage"/fonts/; \
	$(SW3Z_BIN) a -x "**/.DS_Store" -x ".DS_Store" "$@" "$$stage"

standalone-system: package-system
	@test -x "$(ENGINE_BIN)" && test -n "$(strip $(SYSTEM_RENDERERS))" || { echo "Build the Wired client and renderer first."; exit 1; }
	mkdir -p "$(SYSTEM_BIN)"
	$(call remove_retired_renderers,$(SYSTEM_BIN))
	cp -f "$(ENGINE_BIN)" $(SYSTEM_RENDERERS) $(SYSTEM_LIBS) "$(SYSTEM_BIN)/"
	mkdir -p "$(SYSTEM_RESOURCES)/system"
	@rm -f "$(SYSTEM_RESOURCES)/system/wired.sw3z"
	cp "$(SYSTEM_ARCHIVE)" "$(SYSTEM_RESOURCES)/system/"

run-shell: standalone-system
	"$(SYSTEM_BIN)/$(notdir $(ENGINE_BIN))" +set fs_installpath "$(SYSTEM_INSTALL)" $(EXTRA_ARGS)

endif
