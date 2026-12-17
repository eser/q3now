-- SPDX-License-Identifier: GPL-3.0-or-later
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors
return { schemaVersion=1, maxActiveActions=1, maxInstances=128, duration=0.02, boundsRadius=338, actions={
 {type="light", id="muzzle-light", material="lightningBolt", startCondition=8192,
  coneInner=16, coneOuter=50, fill=0.67, bounce=0.05, volume=1, attenuation=1, cookie=1,
  bloomGain=1.16, bloomRadius=0.23, bloomPower=3, bloomTint={.85,.95,1},
  radius={272,272,272}, radiusEnd={272,272,272}, forwardReach=66, radiusJitter=0,
  color={.59,.75,1.14,1}, duration=.001, fadeOut=0.0, flags={"noShadows"}},
} }
