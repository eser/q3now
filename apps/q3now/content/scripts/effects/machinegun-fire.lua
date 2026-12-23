-- SPDX-License-Identifier: GPL-3.0-or-later
-- The light uses the parent tag even when the optional flash mesh is absent.
return { schemaVersion=1, maxActiveActions=5, maxInstances=128, duration=0.046, boundsRadius=310, actions={
 {type="sound",id="fire-0",sound="sound/weapons/machinegun/machgf1b.opus",channel=1,sourceBound=1,startCondition=4160},
 {type="sound",id="fire-1",sound="sound/weapons/machinegun/machgf2b.opus",channel=1,sourceBound=1,startCondition=4224},
 {type="sound",id="fire-2",sound="sound/weapons/machinegun/machgf3b.opus",channel=1,sourceBound=1,startCondition=4352},
 {type="sound",id="fire-3",sound="sound/weapons/machinegun/machgf4b.opus",channel=1,sourceBound=1,startCondition=4608},
 {type="light", id="muzzle-light", material="bulletExplosion", startCondition=8192,
  coneInner=19, coneOuter=53, fill=0.47, bounce=0.05, volume=0.5, attenuation=0, cookie=0,
  bloomGain=1.18, bloomRadius=0.21, bloomPower=3, bloomTint={1,.96,.88},
  radius={245,245,245}, radiusEnd={146,146,146}, forwardReach=56, radiusJitter=9,
  color={1.12,.87,.45,1}, duration=.001, fadeOut=0.034, flags={"loop","noShadows"}},
} }
