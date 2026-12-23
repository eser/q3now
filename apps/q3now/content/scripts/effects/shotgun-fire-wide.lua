-- SPDX-License-Identifier: GPL-3.0-or-later
-- HEAD's secondary-fire event starts the regular shotgun report and then the
-- sawed-off report (currently the same asset) on the same entity/channel. Keep
-- both authored occurrences: resource deduplication must not erase semantics.
return { schemaVersion=1, maxActiveActions=4, maxInstances=128, duration=0.082, boundsRadius=379, actions={
 {type="sound",id="fire-primary",sound="sound/weapons/shotgun/sshotf1b.opus",channel=1,sourceBound=1,startCondition=4096},
 {type="sound",id="fire-secondary",sound="sound/weapons/shotgun/sshotf1b.opus",channel=1,sourceBound=1,startCondition=4096},
 {type="screenShake",id="kick",duration=.2,magnitude=1,decayExponent=2,mode=1,maxAngles={3,0,1.5},maxOffset={0,0,0},startCondition=6144},
 {type="light", id="muzzle-light", material="bulletExplosion", startCondition=8192,
  coneInner=42, coneOuter=82, fill=0.67, bounce=0.1, volume=1, attenuation=0, cookie=3,
  bloomGain=1.34, bloomRadius=0.34, bloomPower=2, bloomTint={1,.94,.86},
  radius={332,332,332}, radiusEnd={205,205,205}, forwardReach=38, radiusJitter=9,
  color={1.26,.79,.35,1}, duration=.001, fadeOut=0.062, flags={"loop","noShadows"}},
} }
