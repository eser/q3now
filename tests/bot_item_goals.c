// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Private game module. Exercise the production item lifecycle inside a real map.
#define G_RunItem RunOriginalItem
#include "g_items.c"
#undef G_RunItem
#include "botlib/be_ai_goal.h"

#define CHECK(expr) do { if (!(expr)) { \
	Com_Log(SEV_WARN, LOG_CH(ch_game), "FAIL item goals: %s\n", #expr); return; \
} } while (0)

static void CheckItemGoals(void) {
	static gclient_t client;
	bot_goal_t goal;
	char name[MAX_QPATH];
	gitem_t *health = BG_FindItem("25 Health");
	CHECK(health);
	gentity_t *player = G_Spawn();
	player->client = &client;
	player->health = client.ps.stats[STAT_HEALTH] = 10;

	gentity_t *fixed = G_Spawn();
	fixed->item = health;
	fixed->classname = health->classname;
	fixed->spawnflags = 1;
	FinishSpawningItem(fixed);
	int n = fixed->s.number;
	CHECK(WiredIntel_GetLevelItemGoal(n - 1, health->classname, &goal) == n);
	CHECK(goal.flags == GFL_ITEM && goal.iteminfo == health - bg_itemlist);
	CHECK(goal.iteminfo == fixed->s.modelindex && goal.maxs[0] == ITEM_RADIUS);
	WiredIntel_GoalName(n, name, sizeof(name));
	CHECK(!strcmp(name, health->pickup_name));
	int handle = trap_BotAllocGoalState(0);
	CHECK(handle);
	trap_BotPushGoal(handle, &goal);
	bot_goal_t top;
	CHECK(trap_BotGetTopGoal(handle, &top) && top.entitynum == n);
	trap_BotFreeGoalState(handle);

	Touch_Item(fixed, player, NULL);
	CHECK(player->health == 35 && !WiredIntel_ItemPresent(fixed));
	CHECK(WiredIntel_ItemRespawnMs(fixed) == 30000 && WiredIntel_ItemGoalGone(&goal));
	CHECK(WiredIntel_GetLevelItemGoal(n - 1, name, &goal) != n);
	CHECK(fixed->think == RespawnItem);
	fixed->think(fixed);
	CHECK(WiredIntel_GetLevelItemGoal(n - 1, name, &goal) == n);
	CHECK(WiredIntel_ItemPresent(fixed) && !WiredIntel_ItemGoalGone(&goal));

	// A late catalog entry follows both optional portal and Harvester entries.
	gitem_t *last = &bg_itemlist[bg_numItems - 1];
	vec3_t zero = {0};
	gentity_t *drop = LaunchItem(last, zero, zero);
	int number = drop->s.number;
	CHECK(WiredIntel_GetLevelItemGoal(number - 1, last->classname, &goal) != number);
	vec3_t settled = { 8, 16, 24 };
	G_SetOrigin(drop, settled);
	CHECK(WiredIntel_GetLevelItemGoal(number - 1, last->classname, &goal) == number);
	CHECK(goal.iteminfo == bg_numItems - 1 && goal.iteminfo == drop->s.modelindex);
	CHECK((goal.flags & GFL_DROPPED) && VectorCompare(goal.origin, settled));
	G_FreeEntity(drop);
	CHECK(WiredIntel_GetLevelItemGoal(number - 1, last->classname, &goal) != number);
	drop = LaunchItem(health, zero, zero);
	G_SetOrigin(drop, settled);
	Touch_Item(drop, player, NULL);
	CHECK(player->health == 60 && drop->freeAfterEvent && !WiredIntel_ItemPresent(drop));
	CHECK(WiredIntel_ItemRespawnMs(drop) == -1);
	G_FreeEntity(drop);
	G_FreeEntity(fixed);
	player->client = NULL;
	G_FreeEntity(player);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS item goals catalog=%d\n", bg_numItems - 1);
}

void G_RunItem(gentity_t *ent) {
	static qboolean checked;
	if (!checked && ent->s.eType == ET_ITEM) {
		checked = qtrue;
		CheckItemGoals();
	}
	RunOriginalItem(ent);
}
