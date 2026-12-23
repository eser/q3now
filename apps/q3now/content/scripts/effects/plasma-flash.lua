-- SPDX-License-Identifier: GPL-3.0-or-later
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors
return { schemaVersion=1, maxActiveActions=1, maxInstances=128, duration=0.049, boundsRadius=269, actions={
 {type="light", id="muzzle-light", material="plasmaExplosion", startCondition=8192,
  coneInner=23, coneOuter=58, fill=0.53, bounce=0.1, volume=1, attenuation=1, cookie=2,
  bloomGain=1.32, bloomRadius=0.25, bloomPower=2, bloomTint={.98,.87,1},
  radius={210,210,210}, radiusEnd={150,150,150}, forwardReach=50, radiusJitter=9,
  color={1.07,.48,1.22,1}, duration=.001, fadeOut=0.038, flags={"loop","noShadows"}},
} }
