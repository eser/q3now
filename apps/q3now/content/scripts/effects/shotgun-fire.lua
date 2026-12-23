-- SPDX-License-Identifier: GPL-3.0-or-later
-- Smoke is a separate occurrence. Only the light trails the 20 ms flash.
return { schemaVersion=1, maxActiveActions=2, maxInstances=128, duration=0.074, boundsRadius=373, actions={
 {type="sound",id="fire",sound="sound/weapons/shotgun/sshotf1b.opus",channel=1,sourceBound=1,startCondition=4096},
 {type="light", id="muzzle-light", material="bulletExplosion", startCondition=8192,
  coneInner=32, coneOuter=70, fill=0.6, bounce=0.1, volume=1, attenuation=0, cookie=0,
  bloomGain=1.29, bloomRadius=0.3, bloomPower=2, bloomTint={1,.94,.86},
  radius={310,310,310}, radiusEnd={186,186,186}, forwardReach=54, radiusJitter=9,
  color={1.25,.87,.41,1}, duration=.001, fadeOut=0.054, flags={"loop","noShadows"}},
} }
