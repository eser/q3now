# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# The public entry points always evaluate paths from the repository root.
id := $(notdir $(CURDIR))
.PHONY: build package release clean
build:
	$(MAKE) -C ../.. stage-$(id)
package:
	$(MAKE) -C ../.. distro-package DISTRO=$(id)
release:
	$(MAKE) -C ../.. release-$(id)
clean:
	$(MAKE) -C ../.. clean-distro DISTRO=$(id)
ifeq ($(id),q3now)
.PHONY: launcher
launcher:
	$(MAKE) -C ../.. create-launcher
endif
