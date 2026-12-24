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
enum { WIRED_ACTION_VERSION = 0x10, WIRED_ACTION_ID_MASK = 0x0f, WIRED_ACTION_EXTENDED = 0x80 };

// IDs above 15 use the high bit as a tag and seven bits for the ID.
// IDs 1..3 and 6 onwards are serialized Q1 attacks. Movement is shared by client
// brains and non-client followers. Order types are provider-local tags.
enum { WIRED_ACTION_MOVE = 4, WIRED_ACTION_COMMAND = 5 };

typedef enum {
	ACTION_REJECTED,
	ACTION_RUNNING,
	ACTION_SUCCEEDED,
	ACTION_CANCELLED
} wired_action_result_t;

typedef struct {
	qboolean (*supports)( void *actor, byte kind );
	void (*begin)( void *actor );
	wired_action_result_t (*advance)( void *actor );
	void (*finish)( void *actor, wired_action_result_t result );
} wired_action_ops_t;

// One owner per actor. A step (including its gameplay event) is synchronous.
// Interrupts are accepted between steps, even when the next tick isn't due.
static inline void wired_action_finish( wired_action_t *action, const wired_action_ops_t *ops,
                                        void *actor, wired_action_result_t result ) {
	if ( !action->kind ) return;
	*action = (wired_action_t){0};
	ops->finish( actor, result );
}

static inline wired_action_result_t wired_action_run( wired_action_t *action,
		const wired_action_ops_t *ops, void *actor, byte kind, byte tag ) {
	// A rejected request never evicts the current action.
	if ( !kind || !ops->supports( actor, kind ) ) return ACTION_REJECTED;
	if ( !action->kind ) {
		*action = (wired_action_t){ kind, tag, 0 };
		if ( ops->begin ) ops->begin( actor );
	}
	if ( action->kind != kind || action->target != tag ) {
		wired_action_finish( action, ops, actor, ACTION_CANCELLED );
		return ACTION_CANCELLED;
	}
	wired_action_result_t result = ops->advance( actor );
	if ( result != ACTION_RUNNING ) wired_action_finish( action, ops, actor, result );
	return result;
}

#endif
