-- SPDX-License-Identifier: GPL-3.0-or-later
-- Fire sound and fading tag_flash light. The grenade model's flash
-- remains the visual source; no synthetic sprite/streak/smoke is introduced.
return { schemaVersion=1, maxActiveActions=2, maxInstances=128, duration=0.057, boundsRadius=309, actions={
 {type="sound",id="fire",sound="sound/weapons/grenade/grenlf1a.opus",channel=1,sourceBound=1,startCondition=4096},
 {type="light", id="muzzle-light", material="grenadeExplosion", startCondition=8192,
  coneInner=28, coneOuter=64, fill=0.6, bounce=0.1, volume=1, attenuation=1, cookie=0,
  bloomGain=1.25, bloomRadius=0.26, bloomPower=2, bloomTint={1,.95,.86},
  radius={252,252,252}, radiusEnd={154,154,154}, forwardReach=48, radiusJitter=9,
  color={1.08,.68,.27,1}, duration=.001, fadeOut=0.042, flags={"loop","noShadows"}},
} }
