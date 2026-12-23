# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

DISTROS := scratch q3now canvasprobe $(project_distros)
distro_goals := $(filter $(addprefix release-,$(DISTROS)) $(addprefix stage-,$(DISTROS)),$(MAKECMDGOALS))
ifneq ($(word 2,$(distro_goals)),)
$(error Build one distribution per make invocation)
endif
requested_distro := $(patsubst release-%,%,$(patsubst stage-%,%,$(distro_goals)))
DISTRO ?= $(or $(requested_distro),q3now)
ifneq ($(words $(DISTRO)),1)
$(error Expected one distribution)
endif
ifeq ($(filter $(DISTROS),$(DISTRO)),)
$(error Unknown distribution $(DISTRO))
endif
ifneq ($(distro_goals),)
ifneq ($(DISTRO),$(requested_distro))
$(error DISTRO conflicts with $(distro_goals))
endif
endif

DISTRO_BUILD := $(if $(filter $(project_distros),$(DISTRO)),$(WIRED_WORKSPACE)/)distros/$(DISTRO)/build
DISTRO_CONTENT := $(DISTRO_BUILD)/content
DISTRO_APPS ?= $($(DISTRO)_APPS)
DISTRO_START ?= $($(DISTRO)_START)
known_apps := $(project_apps) $(notdir $(patsubst %/app.json,%,$(wildcard apps/*/app.json)))
ifneq ($(filter-out $(known_apps),$(DISTRO_APPS)),)
$(error Unknown application in DISTRO_APPS: $(DISTRO_APPS))
endif
ifneq ($(words $(DISTRO_APPS)),$(words $(sort $(DISTRO_APPS))))
$(error Duplicate application in DISTRO_APPS)
endif
ifneq ($(strip $(DISTRO_START)),)
ifneq ($(filter $(DISTRO_APPS),$(DISTRO_START)),$(DISTRO_START))
$(error DISTRO_START must name a bundled application)
endif
ifneq ($(words $(DISTRO_START)),1)
$(error Only one startup application can be selected)
endif
endif
# The q3now launcher imports retail data and opens the game-v1 adapter.
# That adapter mounts base/ instead of the shell's system/ root.
ifeq ($(DISTRO),q3now)
ifneq ($(DISTRO_START),q3now)
$(error The q3now launcher requires q3now as its startup application)
endif
else ifneq ($(filter q3now,$(DISTRO_APPS)),)
$(error Use the q3now distribution for game-v1 packages)
endif
canvas_apps := $(filter-out q3now,$(DISTRO_APPS))

.PHONY: _package-distro _distro-content _clean-distro clean-distros
_package-distro: $(if $(filter q3now,$(DISTRO_APPS)),build-q3now)
	$(MAKE) _distro-content DISTRO=$(DISTRO) SOURCE_VERSION="$(SOURCE_VERSION)"

# Build a fresh allowlisted tree, also used by the release recipes. Never
# collect all archives from build/apps or copy an installed user profile.
_distro-content: $(addprefix package-,$(DISTRO_APPS)) $(if $(filter q3now,$(DISTRO_APPS)),,package-wired-system)
	rm -rf "$(DISTRO_CONTENT)"
ifneq ($(filter q3now,$(DISTRO_APPS)),)
	$(call install_pack,$(DISTRO_CONTENT)/base)
else
	mkdir -p "$(DISTRO_CONTENT)/system"
	cp "$(SYSTEM_ARCHIVE)" "$(DISTRO_CONTENT)/system/"
endif
	@set -e; for app in $(canvas_apps); do \
	  dest="$(DISTRO_CONTENT)/apps/$$app"; mkdir -p "$$dest"; \
	  cp "$(APP_PACKAGES)/$$app"/pax01.sw3z "$(APP_PACKAGES)/$$app"/pax01.sw3z.manifest.json "$$dest/"; \
	  python3 tools/check_app_package.py "$(SW3Z_BIN)" "$$dest"; \
	done

_clean-distro:
	rm -rf "$(DISTRO_BUILD)"
ifeq ($(DISTRO),q3now)
_clean-distro: clean-q3now-launcher
endif
clean-distros:
	rm -rf $(foreach id,$(filter-out $(project_distros),$(DISTROS)),distros/$(id)/build)
