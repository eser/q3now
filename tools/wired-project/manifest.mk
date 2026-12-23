# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

project_root := $(or $(WIRED_WORKSPACE),$(CURDIR))
project_ids := $(shell python3 "$(WIRED_ROOT)/tools/wired-project/manifest.py" "$(project_root)")
ifeq ($(strip $(project_ids)),)
$(error Invalid Wired project in $(project_root))
endif
project_apps := $(patsubst app/%,%,$(filter app/%,$(project_ids)))
project_distros := $(patsubst distro/%,%,$(filter distro/%,$(project_ids)))
