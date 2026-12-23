-- SPDX-License-Identifier: GPL-3.0-or-later
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors
return { schemaVersion=1, maxActiveActions=1, maxInstances=128, duration=0.02, boundsRadius=272, actions={
 {type="light", id="muzzle-light", material="bulletExplosion", startCondition=8192,
  coneInner=36, coneOuter=80, fill=0.8, bounce=0.1, volume=0.5, attenuation=0, cookie=0,
  bloomGain=1.08, bloomRadius=0.18, bloomPower=3, bloomTint={1,.98,.91},
  radius={244,244,244}, radiusEnd={244,244,244}, forwardReach=28, radiusJitter=0,
  color={.85,.66,.28,1}, duration=.001, fadeOut=0.0, flags={"noShadows"}},
} }
