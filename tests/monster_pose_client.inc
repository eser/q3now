// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static const char *wired_probe_model(const char *name) {
	char mode[8];
	trap_Cvar_VariableStringBuffer("pose_iqm", mode, sizeof(mode));
	return mode[0] == '1' && !Q_stricmp(name, "soldier") ? "poseiqm" : name;
}

static void wired_probe_capture(centity_t *cent, const clientInfo_t *ci, int old, int frame, float back) {
	const entityState_t *s = &cent->currentState;
	static int last;
	if (fabsf(cent->lerpOrigin[0]-80) > 1 || fabsf(cent->lerpOrigin[1]-554) > 1 ||
	    !s->time2 || (s->legsAnim & ~ANIM_TOGGLEBIT) != MANIM_ATTACK ||
	    s->frame < 81 || s->frame > 89 || s->frame == last) return;
	last = s->frame;
	Com_Log(SEV_INFO, LOG_CH(ch_cgame), "POSE client %d %d %d %d %d %.3f %d\n",
	        s->number, s->frame, ci->iqmSegmented, old, frame, back, cg.time - s->time);
	char cmd[96];
	Com_sprintf(cmd, sizeof(cmd), "screenshot shot%d png silent\n", s->frame);
	trap_SendConsoleCommand(cmd);
}
