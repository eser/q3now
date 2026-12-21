-- Visor — cybernetic duelist. Enhanced optics: railgun specialist.
-- Clinical precision, reads enemy movement, rewards patience.
-- Bot data: bot/main.lua (traits/aim/movement) + bot/chats.lua
return {
    archetype    = "mechanized_male",
    name         = "Visor",
    display_name = "^3Visor",
    nicknames    = { "visor", "goggles" },
    bio          = "A cybernetic gladiator with enhanced optics. Sees everything.",
    role         = "duelist",
    bot_eligible = true,

    model        = {
        icon = "./icon_default.png",
        -- String-form skin: one texture applied to every surface via customShader.
        -- Table-form skin with paintable=true: per-surface .skin file via customSkin.
        skins = {
            default   = {
                paintable = true,
                u_torso   = "./skin_default.png",
                l_legs    = "./skin_default.png",
                h_head    = "./skin_default.png"
            },
            -- Straight alpha stores paint coverage, RGB stores neutral albedo.
            neutral   = { paintable = true, default = "./visor_neutral.png" },
            original  = "./skin_original.jpg",
            deadlight = "./skin_deadlight.png",
            shade     = "./skin_shade.png",
        },
    },
}
