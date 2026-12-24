// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Arena surfaces whose original stage definitions or video are absent.
// Use canonical paths from the free package. Keep volume and sky semantics.

textures/proto2/mpteam3_movie
{
	surfaceparm nolightmap
	cull disable
	{
		map textures/proto2/shiny_black.png
		tcGen environment
	}
	{
		map textures/sfx/console01.png
		blendFunc add
		rgbGen wave sin 0.7 0.15 0 0.5
	}
}

textures/13dawn/lava_800
{
	surfaceparm lava
	surfaceparm nolightmap
	{
		map textures/liquids/lava.png
		tcMod scroll 0.02 0.01
	}
	{
		map textures/liquids/lavacrust.png
		blendFunc filter
		tcMod scroll 0.01 0.015
	}
}

textures/13dawn/lava_fall
{
	surfaceparm lava
	surfaceparm nolightmap
	{
		map textures/liquids/lava.png
		tcMod scroll 0 -0.24
	}
	{
		map textures/liquids/lavacrust.png
		blendFunc filter
		tcMod scroll 0.01 0.015
	}
}

textures/13dawn/lava_flat_400
{
	surfaceparm lava
	surfaceparm nolightmap
	{
		map textures/liquids/lava.png
		tcMod scroll 0.02 0.01
	}
	{
		map textures/liquids/lavacrust.png
		blendFunc filter
		tcMod scroll 0.01 0.015
	}
}

textures/13dawn/lava_flat_alpha
{
	surfaceparm lava
	surfaceparm nolightmap
	{
		map textures/liquids/lava.png
		tcMod scroll 0.02 0.01
	}
	{
		map textures/liquids/lavacrust.png
		blendFunc filter
		tcMod scroll 0.01 0.015
	}
}

textures/13dawn/lava_roll
{
	surfaceparm lava
	surfaceparm nolightmap
	{
		map textures/liquids/lava.png
		tcMod scroll 0.02 0.01
	}
	{
		map textures/liquids/lavacrust.png
		blendFunc filter
		tcMod scroll 0.01 0.015
	}
}

textures/13dawn/lava_wave
{
	surfaceparm lava
	surfaceparm nolightmap
	{
		map textures/liquids/lava.png
		tcMod scroll 0.02 0.01
	}
	{
		map textures/liquids/lavacrust.png
		blendFunc filter
		tcMod scroll 0.01 0.015
	}
}

textures/13dawn/sky
{
	surfaceparm sky
	surfaceparm nolightmap
	skyparms - 512 -
	{
		map textures/skies/killsky_1.jpg
		tcMod scroll 0.01 0.01
	}
	{
		map textures/skies/killsky_2.jpg
		blendFunc blend
		tcMod scroll 0.025 0.018
	}
}

textures/charon/charon_fogyellow
{
	surfaceparm fog
	surfaceparm nonsolid
	surfaceparm trans
	fogparms ( 0.48 0.36 0.1 ) 512
}

textures/decker_sky/night_sky
{
	surfaceparm sky
	surfaceparm nolightmap
	skyparms - 512 -
	{
		map textures/decker_sky/night_sky_back.png
		tcMod scroll 0.01 0.01
	}
	{
		map textures/decker_sky/night_sky_front.png
		blendFunc blend
		tcMod scroll 0.025 0.018
	}
}

textures/ik_sky/ik_sky_night
{
	surfaceparm sky
	surfaceparm nolightmap
	skyparms - 512 -
	{
		map textures/ik_sky/ik_sky_night_back.jpg
		tcMod scroll 0.01 0.01
	}
	{
		map textures/ik_sky/ik_sky_night_front.jpg
		blendFunc blend
		tcMod scroll 0.025 0.018
	}
}

textures/liquids/lavafloor
{
	surfaceparm lava
	surfaceparm nolightmap
	{
		map textures/liquids/lava.png
		tcMod scroll 0.02 0.01
	}
	{
		map textures/liquids/lavacrust.png
		blendFunc filter
		tcMod scroll 0.01 0.015
	}
}

textures/mrcq3t6/fireportal
{
	surfaceparm nolightmap
	cull disable
	{
		map textures/sfx/fireswirl2.jpg
		tcMod rotate 30
	}
	{
		map textures/phantgothic/phantgothic_portal_3.png
		blendFunc blend
	}
}

textures/mrcq3t6/sky1
{
	surfaceparm sky
	surfaceparm nolightmap
	skyparms - 512 -
	{
		map textures/skies/killsky_1.jpg
		tcMod scroll 0.01 0.01
	}
	{
		map textures/skies/killsky_2.jpg
		blendFunc blend
		tcMod scroll 0.025 0.018
	}
}

textures/phantgothic/phantgothic_portal
{
	surfaceparm nolightmap
	cull disable
	{
		map textures/sfx/fireswirl2.jpg
		tcMod rotate 30
	}
	{
		map textures/phantgothic/phantgothic_portal_3.png
		blendFunc blend
	}
}

textures/skies/mp_drakeq
{
	surfaceparm sky
	surfaceparm nolightmap
	skyparms env/mp_drakeq/drakeq - -
}

textures/ztn3dm1/hellfog01
{
	surfaceparm fog
	surfaceparm nonsolid
	surfaceparm trans
	fogparms ( 0.24 0.05 0.02 ) 512
}

textures/ztn3dm1/lava_1500
{
	surfaceparm lava
	surfaceparm nolightmap
	{
		map textures/liquids/lava.png
		tcMod scroll 0.02 0.01
	}
	{
		map textures/liquids/lavacrust.png
		blendFunc filter
		tcMod scroll 0.01 0.015
	}
}

textures/ztn3dm1/sky_200
{
	surfaceparm sky
	surfaceparm nolightmap
	skyparms - 512 -
	{
		map textures/skies/killsky_1.jpg
		tcMod scroll 0.01 0.01
	}
	{
		map textures/skies/killsky_2.jpg
		blendFunc blend
		tcMod scroll 0.025 0.018
	}
}
