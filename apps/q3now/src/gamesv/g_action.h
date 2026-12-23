// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef G_ACTION_H
#define G_ACTION_H

// Only this cursor is serialized. Handlers belong to the action provider.
// Target tags 0 and 1 are reserved for unbound / legacy behavior slots.
typedef struct {
	byte kind;
	byte target;
	unsigned short cursor;
} wired_action_t;

// Wire format in the existing four-byte behavior slot. Version zero is
// the original untagged Q1 chain. Keep zeroed idle slots byte-identical.
enum { WIRED_ACTION_VERSION = 0x10, WIRED_ACTION_ID_MASK = 0x0f };

typedef enum {
	ACTION_RUNNING,
	ACTION_SUCCEEDED,
	ACTION_CANCELLED
} wired_action_result_t;

typedef struct {
	void (*begin)( gentity_t *actor );
	wired_action_result_t (*advance)( gentity_t *actor, gentity_t *target );
	void (*finish)( gentity_t *actor, wired_action_result_t result );
} wired_action_ops_t;

// One owner per actor. A step (including its gameplay event) is synchronous.
// Interrupts are accepted between steps, even when the next tick isn't due.
static inline void wired_action_finish( wired_action_t *action, const wired_action_ops_t *ops,
                                        gentity_t *actor, wired_action_result_t result ) {
	if ( !action->kind ) return;
	*action = (wired_action_t){0};
	ops->finish( actor, result );
}

static inline wired_action_result_t wired_action_run( wired_action_t *action,
		const wired_action_ops_t *ops, gentity_t *actor, gentity_t *target, byte kind, byte tag ) {
	if ( !action->kind ) {
		if ( !kind ) return ACTION_CANCELLED;
		*action = (wired_action_t){ kind, tag, 0 };
		ops->begin( actor );
	}
	if ( action->kind != kind || action->target != tag ) {
		wired_action_finish( action, ops, actor, ACTION_CANCELLED );
		return ACTION_CANCELLED;
	}
	wired_action_result_t result = ops->advance( actor, target );
	if ( result != ACTION_RUNNING ) wired_action_finish( action, ops, actor, result );
	return result;
}

#endif
