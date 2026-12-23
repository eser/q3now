// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Private Ninja probe only. All times except SDL event stamps are uptime ns.
#include <SDL3/SDL.h>
#include <time.h>
#include <stdio.h>
#include <stdlib.h>

typedef unsigned long long wired_tick_t;
static struct {
	wired_tick_t offset, stamp;
	int action;
} replay[100000];
static unsigned count;
static wired_tick_t stages[500000][7], cpu_start, cpu_cost;
static wired_tick_t start, refill;
static SDL_Thread *producer;
static int stop;
static wired_tick_t frames[500000][16], motion, press;
static unsigned used;

static wired_tick_t wired_now(void) { return clock_gettime_nsec_np(CLOCK_UPTIME_RAW); }

static int SDLCALL wired_produce(void *unused) {
	(void)unused;
	for (unsigned i=0; i<count; ++i) {
		const wired_tick_t target = start + replay[i].offset;
		for (;;) {
			if (__atomic_load_n(&stop, __ATOMIC_ACQUIRE)) return 1;
			wired_tick_t now = wired_now();
			if (now >= target) break;
			SDL_DelayPrecise(target-now > 10000000 ? 10000000 : target-now);
		}
		SDL_Event e = {0};
		int action = replay[i].action;
		if (action == 100 || action == 101) {
			e.type = action == 100 ? SDL_EVENT_MOUSE_BUTTON_DOWN : SDL_EVENT_MOUSE_BUTTON_UP;
			e.button.button = SDL_BUTTON_LEFT;
			e.button.down = action == 100;
			e.button.which = 10000+i;
		} else {
			e.type = SDL_EVENT_MOUSE_MOTION;
			e.motion.xrel = action;
			e.motion.which = 10000+i;
		}
		e.common.timestamp = SDL_GetTicksNS();
		if (!SDL_PushEvent(&e)) return 2;
	}
	return 0;
}

void wired_received(unsigned device, Uint64 stamp) {
	if (device >= 10000 && device-10000 < count) replay[device-10000].stamp = stamp;
}

static void wired_finish_probe(void) {
	__atomic_store_n(&stop,1,__ATOMIC_RELEASE);
	int failed = 1;
	if (producer) SDL_WaitThread(producer,&failed);
	FILE *out = fopen("frames.bin","wb");
	if (!out) return;
	fwrite(frames,sizeof frames[0],used,out);
	fclose(out);
	out = fopen("stages.bin","wb");
	if (!out) return;
	fwrite(stages,sizeof stages[0],used,out);
	fclose(out);
	out = fopen("events.txt","w");
	if (!out) return;
	fprintf(out,"%llu %d %u\n",start,failed,count);
	for (unsigned i=0; i<count; ++i)
		fprintf(out,"%llu %llu %d\n",replay[i].offset,replay[i].stamp,replay[i].action);
	fclose(out);
}

extern SDL_Window *SDL_window;

int wired_synthetic(unsigned device) {
	return producer && device >= 10000 && device - 10000 < count &&
		(getenv("WIRED_TEST_HIDDEN") || getenv("WIRED_TEST_WINDOWED"));
}

static void wired_trial(wired_ral_frame_t *f, int focused, int ready) {
	if (!start && Cvar_VariableIntegerValue("wired_trial")) {
		FILE *in = fopen("schedule.txt","r");
		if (!in) abort();
		while (count < ARRAY_LEN(replay) &&
			fscanf(in,"%llu%d",&replay[count].offset,&replay[count].action)==2) ++count;
		fclose(in);
		const SDL_DisplayMode *mode = SDL_GetCurrentDisplayMode(SDL_GetPrimaryDisplay());
		fprintf(stderr,"TASK280 Hz=%.3f flags=%d%d%d%d cap=%d HUD=%d gun=%d\n",
			mode ? mode->refresh_rate : 0, Cvar_VariableIntegerValue("cl_frameAdmission"),
			Cvar_VariableIntegerValue("cl_inputWake"),Cvar_VariableIntegerValue("cl_motionPacing"),
			Cvar_VariableIntegerValue("cl_inputWakeSpread"),Cvar_VariableIntegerValue("com_maxfps"),
			Cvar_VariableIntegerValue("cg_drawHUD"),Cvar_VariableIntegerValue("cg_drawGun"));
		if (getenv("WIRED_TEST_HIDDEN")) fprintf(stderr,"TASK280 profile=background\n");
		if (getenv("WIRED_TEST_WINDOWED")) fprintf(stderr,"TASK280 profile=windowed\n");
		if (getenv("WIRED_TEST_FULLSCREEN")) {
			int width = 0, height = 0;
			SDL_GetWindowSizeInPixels(SDL_window, &width, &height);
			fprintf(stderr, "TASK280 profile=fullscreen pixels=%dx%d\n", width, height);
		}
		start = wired_now()+500000000;
		refill = start;
		producer = SDL_CreateThread(wired_produce,"aim",NULL);
	}
	if (!start || !producer) return;
	if (used == ARRAY_LEN(frames)) abort();
	wired_tick_t a = wired_now(), s = SDL_GetTicksNS(), b = wired_now();
	const usercmd_t *cmd = &clientActiveApp->cl.cmds[clientActiveApp->cl.cmdNumber & CMD_MASK];
	// Preserve actual foreground evidence. A hidden sample has its own tag.
	const SDL_WindowFlags flags = SDL_window ? SDL_GetWindowFlags(SDL_window) : 0;
	const int state = !ready ? 0 : getenv("WIRED_TEST_HIDDEN")
		? ((flags & SDL_WINDOW_HIDDEN) && !(flags & SDL_WINDOW_INPUT_FOCUS) ? 2 : 0)
		: getenv("WIRED_TEST_WINDOWED")
		? ((flags & SDL_WINDOW_NOT_FOCUSABLE) && !(flags & (SDL_WINDOW_INPUT_FOCUS | SDL_WINDOW_HIDDEN | SDL_WINDOW_MINIMIZED)) ? 3 : 0)
		: getenv("WIRED_TEST_FULLSCREEN")
		? (focused && (flags & SDL_WINDOW_FULLSCREEN) && (flags & SDL_WINDOW_INPUT_FOCUS) &&
			!(flags & (SDL_WINDOW_HIDDEN | SDL_WINDOW_MINIMIZED)) ? 4 : 0)
		: focused;
	wired_tick_t row[] = {f->id, a, s, b, motion, press, f->commandNs, f->submitNs,
		f->presentNs, state, f->limiterNs, f->inputNs, f->backlog+1, cmd->buttons, cmd->weapon, cmd->angles[1]};
	wired_tick_t stage[] = {f->id, f->slotBeginNs, f->slotEndNs, f->acquireBeginNs,
		f->acquireEndNs, f->renderNs, cpu_cost};
	memcpy(stages[used],stage,sizeof stage);
	memcpy(frames[used++],row,sizeof row);
	motion = press = 0;
	// Keep the same weapon for the entire replay without blocking +attack.
	if (b >= refill) {
		Cbuf_ExecuteText(EXEC_APPEND,"cmd give ammo\n");
		refill += 20000000000ULL;
	}
	if (!state || b >= start + (wired_tick_t)Cvar_VariableIntegerValue("wired_trial")*1000000000+300000000) {
		wired_finish_probe();
		producer = NULL;
		Cbuf_ExecuteText(EXEC_INSERT,"quit\n");
	}
}
extern Uint64 wired_button_stamp(void);
