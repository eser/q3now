# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

ifndef WIRED_ROOT_BUILD
.PHONY: clean package build run
package:
	$(MAKE) -C ../.. package-canvasprobe
build:
	$(MAKE) -C ../.. package-canvasprobe
run:
	$(MAKE) -C ../.. run-canvasprobe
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

endif
