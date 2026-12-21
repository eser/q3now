-- SPDX-License-Identifier: GPL-3.0-or-later
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors
return {
    archetype = "humanoid_male",
    name = "Bastion",
    display_name = "Bastion",
    role = "duelist",
    selectable = true,
    model = {
        parts = { "bastion_natural" },
        icon = "./icon_default.png",
        skins = {
            default = "./bastion_basecolor.png",
            neutral = { paintable = true, default = "./bastion_neutral.png" },
        },
    },
}
