# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

# Included by the consuming project's top-level Makefile.
override WIRED_ROOT := $(abspath $(WIRED_ROOT))
export WIRED_ROOT
export PYTHONPATH := $(WIRED_ROOT)/build/font-tools-deps$(if $(PYTHONPATH),:$(PYTHONPATH))
.DEFAULT_GOAL := package
include $(WIRED_ROOT)/tools/wired-project/manifest.mk
DISTRO ?= $(firstword $(project_distros))
APP ?= $(firstword $(project_apps))
ifneq ($(words $(APP)),1)
$(error Select one APP)
endif
ifneq ($(words $(DISTRO)),1)
$(error Select one DISTRO)
endif
ifneq ($(filter $(project_apps),$(APP)) $(filter $(project_distros),$(DISTRO)),$(APP) $(DISTRO))
$(error Unknown APP or DISTRO)
endif
engine = $(MAKE) -C "$(WIRED_ROOT)" WIRED_WORKSPACE="$(CURDIR)" BUILD_DIR="$(CURDIR)/build" DISTRO=$(DISTRO) PRODUCT_NAME=$(DISTRO) USE_WASM=0 CMAKE_EXTRA_FLAGS="$(CMAKE_EXTRA_FLAGS) -DBUILD_GAME_LIBRARIES=OFF"

.PHONY: package build standalone run web stage release clean package-app
package:
	+$(engine) _package-distro
package-app:
	+$(engine) package-$(APP)
build:
	+$(engine) build-wired
standalone run: build
	+$(engine) $@-$(APP)
web:
	bash apps/$(APP)/tools/web.sh
stage release:
	+$(engine) $@-$(DISTRO)
clean:
	+$(engine) _clean-distro
	rm -rf "$(CURDIR)/build"
