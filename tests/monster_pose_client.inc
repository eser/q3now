// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static const char *wired_probe_model(const char *name) {
	char mode[8];
	trap_Cvar_VariableStringBuffer("pose_iqm", mode, sizeof(mode));
	return mode[0] == '1' && !Q_stricmp(name, "soldier") ? "poseiqm" : name;
}

static void wired_probe_capture(centity_t *cent, const clientInfo_t *ci, int old, int frame, float back) {
	const entityState_t *s = &cent->currentState;
	static int last = -1, order;
	char mode[8];
	trap_Cvar_VariableStringBuffer("pose_oldone", mode, sizeof(mode));
	if (mode[0] == '1') {
		if (Q_stricmp(CG_ConfigString(CS_MODELS + s->modelindex2), "characters/oldone/tag")) return;
		if (!s->time2 || last == s->frame) return;
		last = s->frame;
		Com_Log(SEV_INFO, LOG_CH(ch_cgame), "POSE client %d %d %d %d\n", s->number, last, old, frame);
		if (last == 10 || last == 49 || last == 62)
			trap_SendConsoleCommand(va("screenshot shot%d png silent\n", last));
		return;
	}
	trap_Cvar_VariableStringBuffer("pose_chthon", mode, sizeof(mode));
	if (mode[0] == '1') {
		if (!s->time2 || last == s->frame) return;
		last = s->frame;
		Com_Log(SEV_INFO, LOG_CH(ch_cgame), "POSE client %d %d %d %d\n", s->number, last, old, frame);
		if (last == 10 || last == 66 || last == 77 || last == 84 || last == 94 || last == 99 || last == 54)
			trap_SendConsoleCommand(va("screenshot shot%d png silent\n", last));
		return;
	}
	int code = s->legsAnim & ~ANIM_TOGGLEBIT;
	if (!s->time2 || (code != MANIM_ATTACK && (code != MANIM_PAIN || s->frame < 162 || s->frame > 191)) ||
	    s->frame == last) return;
	if (last == -1 && !ci->iqmSegmented) {
		mdlAnimRange_t ranges[64];
		int count = trap_R_GetMDLAnimations(ci->bodyModel, ranges, 64);
		for (int i = 0; i < count; i++)
			Com_Log(SEV_INFO, LOG_CH(ch_cgame), "POSE range %s %d %d\n",
			        ranges[i].label, ranges[i].first_frame, ranges[i].num_frames);
	}
	last = s->frame;
	Com_Log(SEV_INFO, LOG_CH(ch_cgame), "POSE client %d %d %d %d %d %.3f %d\n",
	        s->number, s->frame, ci->iqmSegmented, old, frame, back, cg.time - s->time);
	char cmd[96];
	Com_sprintf(cmd, sizeof(cmd), "screenshot shot%d png silent\n", (s->generic1 & WIRED_NEXT_POSE) ? ++order : s->frame);
	trap_SendConsoleCommand(cmd);
}
