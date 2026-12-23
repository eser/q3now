-- SPDX-License-Identifier: GPL-3.0-or-later
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors
-- Rail pulse expands as it dims. Audio stays in cgame.
return { schemaVersion=1, maxActiveActions=1, maxInstances=128, duration=0.064, boundsRadius=431, actions={
 {type="light", id="muzzle-light", material="railDisc", startCondition=8192,
  coneInner=12, coneOuter=41, fill=0.4, bounce=0.1, volume=1.5, attenuation=0, cookie=2,
  bloomGain=1.4, bloomRadius=0.24, bloomPower=3, bloomTint={1,.93,.89},
  radius={242,242,242}, radiusEnd={310,310,310}, forwardReach=112, radiusJitter=9,
  color={1.22,.55,.20,1}, duration=.001, fadeOut=0.053, flags={"loop","noShadows"}},
} }
