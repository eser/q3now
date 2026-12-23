# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

canvas_ids := canvasprobe $(project_apps)
canvas_dir = $(if $(filter $(project_apps),$*),$(WIRED_WORKSPACE)/)apps/$*
canvas_out = $(APP_PACKAGES)/$*
canvas_file = $(canvas_out)/pax01.sw3z
.PHONY: $(foreach action,package standalone run clean,$(addprefix $(action)-,$(canvas_ids)))

$(addprefix package-,$(canvas_ids)): package-%: $(SW3Z_BIN)
	mkdir -p "$(canvas_out)"
	@set -eu; stage=$$(mktemp -d "$(canvas_out)/stage.XXXXXX"); \
	trap 'rm -rf "$$stage"' EXIT; \
	cp -R "$(canvas_dir)/content/." "$$stage/"; \
	cp "$(canvas_dir)/app.json" "$$stage/"; \
	$(SW3Z_BIN) a -x "**/.DS_Store" -x ".DS_Store" "$(canvas_file)" "$$stage"
	cp "$(canvas_dir)/app.json" "$(canvas_out)/"
	$(SW3Z_BIN) manifest create --id $*.content.client --owner $* \
		--version "$(SOURCE_VERSION)" --role client --os any --arch any \
		--abi wired-content-v1 --provides $*.client \
		--file "pax01.sw3z=$(canvas_file)" --out "$(canvas_file).manifest.json"
	python3 tools/check_app_package.py "$(SW3Z_BIN)" "$(canvas_out)"

$(addprefix standalone-,$(canvas_ids)): standalone-%: standalone-wired package-%
	mkdir -p "$(SYSTEM_RESOURCES)/apps/$*"
	cp "$(canvas_file)" "$(canvas_file).manifest.json" "$(SYSTEM_RESOURCES)/apps/$*/"

$(addprefix run-,$(canvas_ids)): run-%: standalone-%
	"$(SYSTEM_BIN)/$(notdir $(ENGINE_BIN))" +set fs_installpath "$(SYSTEM_INSTALL)" +set cl_startApp $* $(EXTRA_ARGS)

$(addprefix clean-,$(canvas_ids)): clean-%:
	rm -rf "$(canvas_out)"
