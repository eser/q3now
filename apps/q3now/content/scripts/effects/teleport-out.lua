-- SPDX-License-Identifier: GPL-3.0-or-later
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors
-- Keep the first-person view clear when the camera is inside the shell.
local actions = {
    { type="particle", id="ions", particle="teleport_ions", maxParticles=12, maxInstances=12,
      delay={.22,.22}, offset={0,0,-16}, lodNear=36, lodFar=900, duration=.001, flags={"loop","analyticBurst"} },
    { type="model", id="shell", model="models/misc/telep.md3", material="teleportEffect",
      offset={0,0,-24}, radialScale={1.28,.48}, twistDegrees=-105, warp=.09,
      color={.66,.86,1,.78}, lodNear=36, duration=.001, fadeIn=.045, fadeOut=.36,
      flags={"loop","noShadows"} },
    { type="light", id="pulse", material="railDisc", offset={0,0,8},
      radius={146,146,146}, radiusEnd={48,48,48}, color={.23,.54,1,1},
      lightLifetime=.32, duration=.001, fadeIn=.055, fadeOut=.265, flags={"loop","noShadows"} },
}
-- Two interleaved helices of sparks. Positions are sampled analytically.
for i=0,9 do
    local level = i % 5
    actions[#actions+1] = {
        type="sprite", id="spark"..i, material="railDisc", radius={.85,2.5},
        offset={0,0,-4 + level*10}, velocity={0,0,-26},
        orbit={35,7,level*53 + (i >= 5 and 180 or 0),-215},
        color={.44,.84,1,.9}, lodNear=36, lodFar=1024,
        duration=.001, fadeIn=.055, fadeOut=.28, flags={"loop"},
    }
end
return { schemaVersion=1, maxActiveActions=#actions, maxInstances=16,
         duration=.64, boundsRadius=180, lodFar=2400, actions=actions }
