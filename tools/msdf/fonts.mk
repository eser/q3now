# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# Included before the system and game package rules. Keep generated files
# separate from authored resources and copy only the declared outputs.
FONT_SRC := assets/_sources/fonts
FONT_OUT := $(BUILD_DIR)/generated/fonts
FONT_BUILD_TMP := $(BUILD_DIR)/fonts
MSDF_BUILD := $(BUILD_DIR)/tools/msdf-atlas-gen
MSDF_ATLAS_GEN := $(MSDF_BUILD)/bin/msdf-atlas-gen$(if $(IS_WINDOWS),.exe)
FONT_PYTHON ?= python3
FONT_PY = PYTHONPATH="$(abspath $(BUILD_DIR)/font-tools-deps)$(if $(PYTHONPATH),:$(PYTHONPATH))" $(FONT_PYTHON)
FONT_WEIGHT_TRANSFORM := fontforge -lang=py -script tools/msdf/font-weight-transform.py
FONT_NAMES := sansman-regular sansman-medium sansman-bold sansman-italic sansman-bold-italic \
              oxanium oxanium-medium sharetechmono jetbrainsmono
FONT_TEXT := $(foreach name,$(FONT_NAMES),$(FONT_OUT)/$(name).png $(FONT_OUT)/$(name).json)
FONT_ICONS := $(FONT_OUT)/wui_icons.png $(FONT_OUT)/wui_icons.json
FONT_FILES := $(FONT_TEXT) $(FONT_ICONS)
FONT_STAMPS := $(FONT_OUT)/.text $(FONT_OUT)/.icons

.PHONY: wui-icons-atlas check-fonts force-font-repair
build-wired-fonts: $(FONT_FILES)
wui-icons-atlas: $(FONT_ICONS)
check-fonts: build-wired-fonts
	$(FONT_PYTHON) -B tools/msdf/verify.py "$(FONT_OUT)"

# Cross builds can supply the verified, platform-independent atlas set.
ifeq ($(FONT_PREBUILT),1)
FONT_STAMPS :=
else
# Apple Make 3.81 has no grouped targets. One producer per set, including
# when an individual file disappears but the completion stamp survives.
$(FONT_TEXT): | $(FONT_OUT)/.text
$(FONT_ICONS): | $(FONT_OUT)/.icons
ifneq ($(filter-out $(wildcard $(FONT_TEXT)),$(FONT_TEXT)),)
$(FONT_OUT)/.text: force-font-repair
endif
ifneq ($(filter-out $(wildcard $(FONT_ICONS)),$(FONT_ICONS)),)
$(FONT_OUT)/.icons: force-font-repair
endif

$(MSDF_ATLAS_GEN): tools/msdf/fonts.mk tools/msdf-atlas-gen/CMakeLists.txt tools/msdf-atlas-gen/msdfgen/CMakeLists.txt
	cmake -G Ninja -S tools/msdf-atlas-gen -B $(MSDF_BUILD) -DCMAKE_BUILD_TYPE=Release \
	  -DCMAKE_CXX_STANDARD=17 -DCMAKE_CXX_FLAGS=-ffp-contract=off \
	  -DMSDF_ATLAS_BUILD_STANDALONE=ON -DMSDF_ATLAS_USE_VCPKG=OFF \
	  -DMSDF_ATLAS_USE_SKIA=OFF -DMSDF_ATLAS_NO_ARTERY_FONT=ON
	cmake --build $(MSDF_BUILD) --parallel $(JOBS) --target msdf-atlas-gen-standalone
	@test -x "$@" && touch "$@"

# Input TTF, runtime atlas name, optional character list.
define wired_font_atlas
$(MSDF_ATLAS_GEN) -font $(1) -charset $(FONT_SRC)/$(or $(3),charset_latin.txt) \
  -type msdf -format png -size 72 -pxrange 8 -dimensions 1024 1024 \
  -imageout $(FONT_OUT)/$(2).png -json $(FONT_OUT)/$(2).json
endef

# Fail before modifying outputs if a required Python module is missing.
$(FONT_BUILD_TMP)/.dependencies: tools/msdf/fonts.mk
	@mkdir -p $(FONT_BUILD_TMP)
	@$(FONT_PY) -c "import fontTools.fontBuilder, fontTools.svgLib.path" || \
	  { echo "Install fontTools as described in tools/msdf/README.md"; exit 1; }
	@touch "$@"

$(FONT_STAMPS): tools/msdf/fonts.mk $(MSDF_ATLAS_GEN) | $(FONT_BUILD_TMP)/.dependencies
$(FONT_OUT)/.text: tools/msdf/font-weight-transform.py tools/msdf/normalize_sansman.py \
  $(FONT_SRC)/charset_latin.txt $(FONT_SRC)/charset_console.txt \
  $(FONT_SRC)/enter-sansman/entsans.ttf $(FONT_SRC)/enter-sansman/entsani.ttf \
  $(FONT_SRC)/enter-sansman/contours.json $(FONT_SRC)/jetbrains-mono/charset.txt \
  $(FONT_SRC)/jetbrains-mono/JetBrainsMono-Regular.ttf $(FONT_SRC)/share-tech-mono/ShareTechMono-Regular.ttf \
  $(FONT_SRC)/oxanium/ttf/Oxanium-Regular.ttf $(FONT_SRC)/oxanium/ttf/Oxanium-Medium.ttf
	@rm -f "$@"
	@mkdir -p $(FONT_OUT) $(FONT_BUILD_TMP)
	@set -e; for variant in regular medium italic; do \
	  src=entsans; delta=-50; \
	  case "$$variant" in medium) delta=-25;; italic) src=entsani;; esac; \
	  log="$(FONT_BUILD_TMP)/sansman-$$variant.log"; \
	  $(FONT_WEIGHT_TRANSFORM) "$(FONT_SRC)/enter-sansman/$$src.ttf" "$(FONT_BUILD_TMP)/sansman-$$variant.ttf" $$delta \
	    >"$$log" 2>&1 || { tail -30 "$$log"; exit 1; }; \
	done
	$(FONT_PY) tools/msdf/normalize_sansman.py $(FONT_SRC)/enter-sansman/contours.json \
	  $(addprefix $(FONT_BUILD_TMP)/,sansman-regular.ttf sansman-medium.ttf sansman-italic.ttf)
	$(call wired_font_atlas,$(FONT_BUILD_TMP)/sansman-regular.ttf,sansman-regular)
	$(call wired_font_atlas,$(FONT_BUILD_TMP)/sansman-medium.ttf,sansman-medium)
	$(call wired_font_atlas,$(FONT_SRC)/enter-sansman/entsans.ttf,sansman-bold)
	$(call wired_font_atlas,$(FONT_BUILD_TMP)/sansman-italic.ttf,sansman-italic)
	$(call wired_font_atlas,$(FONT_SRC)/enter-sansman/entsani.ttf,sansman-bold-italic)
	$(call wired_font_atlas,$(FONT_SRC)/oxanium/ttf/Oxanium-Regular.ttf,oxanium)
	$(call wired_font_atlas,$(FONT_SRC)/oxanium/ttf/Oxanium-Medium.ttf,oxanium-medium)
	$(call wired_font_atlas,$(FONT_SRC)/share-tech-mono/ShareTechMono-Regular.ttf,sharetechmono,charset_console.txt)
	$(call wired_font_atlas,$(FONT_SRC)/jetbrains-mono/JetBrainsMono-Regular.ttf,jetbrainsmono,jetbrains-mono/charset.txt)
	@touch "$@"

$(FONT_OUT)/.icons: tools/msdf/build_wui_icons.py $(FONT_SRC)/wui-icons $(wildcard $(FONT_SRC)/wui-icons/*.svg)
	@rm -f "$@"
	$(FONT_PY) tools/msdf/build_wui_icons.py --build-dir "$(FONT_BUILD_TMP)" \
	  --output-dir "$(FONT_OUT)" --generator "$(MSDF_ATLAS_GEN)"
	@touch "$@"
endif
