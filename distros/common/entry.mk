# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# The public entry points always evaluate paths from the repository root.
id := $(notdir $(CURDIR))
.PHONY: build package release clean
build:
	$(MAKE) -C ../.. stage-$(id)
package:
	$(MAKE) -C ../.. _package-distro DISTRO=$(id)
release:
	$(MAKE) -C ../.. release-$(id)
clean:
	$(MAKE) -C ../.. _clean-distro DISTRO=$(id)
ifeq ($(id),q3now)
.PHONY: launcher
launcher:
	$(MAKE) -C ../.. create-q3now-launcher
endif
