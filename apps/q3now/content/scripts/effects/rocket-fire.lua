-- SPDX-License-Identifier: GPL-3.0-or-later
-- Fire sound and fading tag_flash light. Rocket exhaust belongs to
-- the projectile trail profile, not to a newly invented muzzle composition.
return { schemaVersion=1, maxActiveActions=2, maxInstances=128, duration=0.069, boundsRadius=357, actions={
 {type="sound",id="fire",sound="sound/weapons/rocket/rocklf1a.opus",channel=1,sourceBound=1,startCondition=4096},
 {type="light", id="muzzle-light", material="rocketExplosion", startCondition=8192,
  coneInner=24, coneOuter=61, fill=0.6, bounce=0.15, volume=1.5, attenuation=0, cookie=0,
  bloomGain=1.35, bloomRadius=0.32, bloomPower=2, bloomTint={1,.90,.81},
  radius={278,278,278}, radiusEnd={170,170,170}, forwardReach=70, radiusJitter=9,
  color={1.21,.69,.30,1}, duration=.001, fadeOut=0.052, flags={"loop"}},
} }
