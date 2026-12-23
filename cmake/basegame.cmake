if(NOT BUILD_GAME_LIBRARIES)
    return()
endif()

include(utils/set_output_dirs)

set(CGAME_SOURCES
    ${Q3NOW_SRC}/gamecl/cg_main.c
    ${Q3NOW_SRC}/gamesv/bg_misc.c
    ${Q3NOW_SRC}/gamesv/bg_weapons.c
    ${Q3NOW_SRC}/gamesv/bg_gametypes.c
    ${Q3NOW_SRC}/gamesv/bg_pmove.c
    ${Q3NOW_SRC}/gamesv/bg_slidemove.c
    ${Q3NOW_SRC}/gamecl/cg_alloc.c
    ${Q3NOW_SRC}/gamecl/cg_atmospheric.c
    ${Q3NOW_SRC}/gamecl/cg_chatfilter.c
    ${Q3NOW_SRC}/gamecl/cg_lensflare.c
    ${Q3NOW_SRC}/gamecl/cg_utils.c
    ${Q3NOW_SRC}/gamesv/bg_tracemap.c
    ${Q3NOW_SRC}/gamecl/cg_consolecmds.c
    ${Q3NOW_SRC}/gamecl/cg_draw.c
    ${Q3NOW_SRC}/gamecl/cg_effects.c
    ${Q3NOW_SRC}/gamecl/cg_ents.c
    ${Q3NOW_SRC}/gamecl/cg_event.c
    ${Q3NOW_SRC}/gamecl/cg_localents.c
    ${Q3NOW_SRC}/gamecl/cg_marks.c
    ${Q3NOW_SRC}/gamecl/cg_monster.c
    ${Q3NOW_SRC}/gamecl/cg_creature.c
    ${Q3NOW_SRC}/gamecl/cg_q1_particles.c
    ${Q3NOW_SRC}/gamecl/cg_playlist.c
    ${Q3NOW_SRC}/gamecl/cg_players.c
    ${Q3NOW_SRC}/gamecl/cg_characters.c
    ${Q3NOW_SRC}/gamecl/cg_playerstate.c
    ${Q3NOW_SRC}/gamecl/cg_predict.c
    ${Q3NOW_SRC}/gamecl/cg_servercmds.c
    ${Q3NOW_SRC}/gamecl/cg_snapshot.c
    ${Q3NOW_SRC}/gamecl/cg_temporal_identity.c
    ${Q3NOW_SRC}/gamecl/cg_view.c
    ${Q3NOW_SRC}/gamecl/cg_weapons.c
    ${Q3NOW_SRC}/gamecl/cg_znudge.c
    ${Q3NOW_SRC}/gamecl/wired/cg_wired_bridge.c
    ${Q3NOW_SRC}/gamecl/wired/cg_wired_fx.c
    ${Q3NOW_SRC}/gamecl/wired/cg_wired_particles.c
    ${Q3NOW_SRC}/gamecl/wired/cg_wired_store.c
    # cinematic-scene evaluator + spline math run cgame-side (pure plain-C, no
    # engine/RAL/VM dep); the scene POD ships in via trap, cgame runs Eval locally.
    ${WIRED_ENGINE_SRC}/qcommon/wired/scene/wired_scene_eval.c
    ${WIRED_ENGINE_SRC}/qcommon/wired/math/wired_curve.c
    # particle curve table + parm evaluator: pure plain-C, split out of the
    # cgame registry so a contract test can compile the exact production
    # code without stubbing cg_local.h.
    ${WIRED_ENGINE_SRC}/qcommon/wired/render/particle_curve.c
)

set(CGAME_BINARY_SOURCES ${Q3NOW_SRC}/gamecl/cg_syscalls.c)

set(GAME_SOURCES
    ${Q3NOW_SRC}/gamesv/g_main.c
    ${Q3NOW_SRC}/gamesv/g_objectives.c
	${Q3NOW_SRC}/gamesv/g_entity_metadata.c
    ${Q3NOW_SRC}/gamesv/g_save.c
    ${Q3NOW_SRC}/gamesv/g_save_registry.c
    ${Q3NOW_SRC}/gamesv/g_save_codec.c
    ${Q3NOW_SRC}/gamesv/g_save_file.c
    ${Q3NOW_SRC}/gamesv/g_save_serialize.c
    ${Q3NOW_SRC}/gamesv/g_save_world.c
    ${Q3NOW_SRC}/gamesv/ai_aware.c
    ${Q3NOW_SRC}/gamesv/ai_chat.c
    ${Q3NOW_SRC}/gamesv/ai_cmd.c
    ${Q3NOW_SRC}/gamesv/ai_dmnet.c
    ${Q3NOW_SRC}/gamesv/ai_dmq3.c
    ${Q3NOW_SRC}/gamesv/ai_dodge.c
    ${Q3NOW_SRC}/gamesv/ai_itemtime.c
    ${Q3NOW_SRC}/gamesv/ai_main.c
    ${Q3NOW_SRC}/gamesv/ai_movement.c
    ${Q3NOW_SRC}/gamesv/ai_team.c
    ${Q3NOW_SRC}/gamesv/ai_vcmd.c
    ${Q3NOW_SRC}/gamesv/ai_weapsel.c
    ${Q3NOW_SRC}/gamesv/bg_misc.c
    ${Q3NOW_SRC}/gamesv/bg_weapons.c
    ${Q3NOW_SRC}/gamesv/bg_gametypes.c
    ${Q3NOW_SRC}/gamesv/bg_pmove.c
    ${Q3NOW_SRC}/gamesv/bg_slidemove.c
    ${Q3NOW_SRC}/gamesv/g_active.c
    ${Q3NOW_SRC}/gamesv/g_arenas.c
    ${Q3NOW_SRC}/gamesv/g_bot.c
    ${Q3NOW_SRC}/gamesv/g_bot_nav.c
    ${Q3NOW_SRC}/gamesv/g_behavior.c
    ${Q3NOW_SRC}/gamesv/g_script_verbs.c
    ${Q3NOW_SRC}/gamesv/wired/bots/g_bot_scripts.c
    ${Q3NOW_SRC}/gamesv/wired/bots/g_wiredintel.c
    ${Q3NOW_SRC}/gamesv/wired/bots/g_belief.c
    ${Q3NOW_SRC}/gamesv/wired/bots/g_sequenced_goal.c
    ${Q3NOW_SRC}/gamesv/wired/bots/g_bot_motionsim.c
    ${Q3NOW_SRC}/gamesv/g_character.c
    ${Q3NOW_SRC}/gamesv/g_client.c
    ${Q3NOW_SRC}/gamesv/g_cmds.c
    ${Q3NOW_SRC}/gamesv/g_lightstyle.c
    ${Q3NOW_SRC}/gamesv/g_combat.c
    ${Q3NOW_SRC}/gamesv/g_crowd.c
    ${Q3NOW_SRC}/gamesv/g_items.c
    ${Q3NOW_SRC}/gamesv/g_mem.c
    ${Q3NOW_SRC}/gamesv/entities/g_misc_q3.c
    ${Q3NOW_SRC}/gamesv/entities/g_misc_q1.c
    ${Q3NOW_SRC}/gamesv/entities/g_trigger_q1.c
    ${Q3NOW_SRC}/gamesv/g_missile.c
    ${Q3NOW_SRC}/gamesv/entities/g_mover_q3.c
    ${Q3NOW_SRC}/gamesv/entities/g_mover_q1.c
    ${Q3NOW_SRC}/gamesv/g_session.c
    ${Q3NOW_SRC}/gamesv/entities/g_spawn.c
    ${Q3NOW_SRC}/gamesv/bg_tracemap.c
    ${Q3NOW_SRC}/gamesv/g_stats.c
    ${Q3NOW_SRC}/gamesv/g_svcmds.c
    ${Q3NOW_SRC}/gamesv/entities/g_target_q3.c
    ${Q3NOW_SRC}/gamesv/g_team.c
    ${Q3NOW_SRC}/gamesv/g_trigger.c
    ${Q3NOW_SRC}/gamesv/g_utils.c
    ${Q3NOW_SRC}/gamesv/g_weapon.c
    ${Q3NOW_SRC}/gamesv/weapons/g_gauntlet.c
    ${Q3NOW_SRC}/gamesv/weapons/g_machinegun.c
    ${Q3NOW_SRC}/gamesv/weapons/g_shotgun.c
    ${Q3NOW_SRC}/gamesv/weapons/g_grenade_launcher.c
    ${Q3NOW_SRC}/gamesv/weapons/g_rocket_launcher.c
    ${Q3NOW_SRC}/gamesv/weapons/g_plasma_rifle.c
    ${Q3NOW_SRC}/gamesv/weapons/g_railgun.c
    ${Q3NOW_SRC}/gamesv/weapons/g_lightning_gun.c
    ${Q3NOW_SRC}/gamesv/weapons/g_grappling_hook.c
    ${Q3NOW_SRC}/gamesv/g_unlagged.c
)

set(GAME_BINARY_SOURCES ${Q3NOW_SRC}/gamesv/g_syscalls.c)

set(GAME_MODULE_SHARED_SOURCES
    ${WIRED_ENGINE_SRC}/qcommon/q_color.c
    ${WIRED_ENGINE_SRC}/qcommon/q_math.c
    ${WIRED_ENGINE_SRC}/qcommon/q_shared.c
    ${WIRED_ENGINE_SRC}/qcommon/q_string.c
	${WIRED_ENGINE_SRC}/qcommon/wired/entity/metadata.c
	${WIRED_ENGINE_SRC}/qcommon/wired/entity/event.c
    # util/ functions extracted from q_shared.c — must ship with every game module
    ${WIRED_ENGINE_SRC}/qcommon/util/math.c
    ${WIRED_ENGINE_SRC}/qcommon/util/hash.c
    ${WIRED_ENGINE_SRC}/qcommon/util/string.c
)

set(CGAME_SOURCES_BASEGAME ${CGAME_SOURCES} ${GAME_MODULE_SHARED_SOURCES})
set(GAME_SOURCES_BASEGAME ${GAME_SOURCES} ${GAME_MODULE_SHARED_SOURCES})

if(BUILD_GAME_LIBRARIES)
    set(GAMECL_MODULE_BINARY ${GAMECL_MODULE})
    set(GAMESV_MODULE_BINARY ${GAMESV_MODULE})

    set(GAMECL_MODULE_BINARY_BASEGAME ${GAMECL_MODULE_BINARY}_${BASEGAME})
    set(GAMESV_MODULE_BINARY_BASEGAME ${GAMESV_MODULE_BINARY}_${BASEGAME})

    # VM_LoadDll uses "_" ARCH_STRING. The renderer suffix already
    # includes the separator, but some targets use a different CPU name.
    set(_GAME_SUFFIX "${RENDEXT}")
    if(WIN32 AND CMAKE_SYSTEM_PROCESSOR MATCHES "^(ARM64|arm64|aarch64)$")
        set(_GAME_SUFFIX _arm64)
    elseif(WIN32 AND CMAKE_SYSTEM_PROCESSOR MATCHES "^(ARM|arm)")
        set(_GAME_SUFFIX _arm32)
    elseif(NOT WIN32 AND RENDEXT STREQUAL "_x86")
        set(_GAME_SUFFIX _i386)
    elseif(NOT RENDEXT)
        set(_GAME_SUFFIX "_${CMAKE_SYSTEM_PROCESSOR}")
    endif()

    add_library(                ${GAMECL_MODULE_BINARY_BASEGAME} SHARED ${CGAME_SOURCES_BASEGAME} ${CGAME_BINARY_SOURCES})
    target_compile_definitions( ${GAMECL_MODULE_BINARY_BASEGAME} PRIVATE CGAME)
    # WIRED_BUILD_ID/DATE reach this lib via the generated header (wired_build_stamp.h).
    # (Q3NOW_GAMEDATE is intentionally NOT injected here: the existing
    # `="${Q3NOW_GAMEDATE}"` form double-quotes the spaced string on the Ninja/Windows
    # toolchain — verified in build.ninja, it mis-escapes even on the engine libs, so
    # `gamedate` is "unknown" engine-wide. Closing that is a separate quote-safe fix.)
    target_include_directories( ${GAMECL_MODULE_BINARY_BASEGAME} PRIVATE ${WIRED_ENGINE_SRC} ${Q3NOW_SRC}/gamecl ${WIRED_ENGINE_SRC}/qcommon)
    target_link_libraries(      ${GAMECL_MODULE_BINARY_BASEGAME} PRIVATE ${COMMON_LIBRARIES})
    set_target_properties(      ${GAMECL_MODULE_BINARY_BASEGAME} PROPERTIES OUTPUT_NAME "${GAMECL_MODULE_BINARY}${_GAME_SUFFIX}" PREFIX "")
    set_output_dirs(            ${GAMECL_MODULE_BINARY_BASEGAME} SUBDIRECTORY ${BASEGAME})

    add_library(                ${GAMESV_MODULE_BINARY_BASEGAME} SHARED ${GAME_SOURCES_BASEGAME} ${GAME_BINARY_SOURCES})
    target_compile_definitions( ${GAMESV_MODULE_BINARY_BASEGAME} PRIVATE QAGAME)
    # WIRED_BUILD_* via generated header; Q3NOW_GAMEDATE left as-is (see gamecl note).
    target_include_directories( ${GAMESV_MODULE_BINARY_BASEGAME} PRIVATE ${WIRED_ENGINE_SRC} ${Q3NOW_SRC}/gamesv ${WIRED_ENGINE_SRC}/botlib ${WIRED_ENGINE_SRC}/qcommon)
    target_link_libraries(      ${GAMESV_MODULE_BINARY_BASEGAME} PRIVATE ${COMMON_LIBRARIES})
    set_target_properties(      ${GAMESV_MODULE_BINARY_BASEGAME} PROPERTIES OUTPUT_NAME "${GAMESV_MODULE_BINARY}${_GAME_SUFFIX}" PREFIX "")
    set_output_dirs(            ${GAMESV_MODULE_BINARY_BASEGAME} SUBDIRECTORY ${BASEGAME})

endif()

if(USE_WASM)
    include(utils/wasm_tools)

    # WIRED_BUILD_ID/DATE reach the wasm modules via the generated header
    # (wired_build_stamp.h is included by g_main.c / cg_main.c, and qcommon is on
    # the wasm INCLUDE_DIRECTORIES). DEFINITIONS unchanged from upstream.
    add_wasm(${GAMESV_MODULE}_wasm
        OUTPUT_NAME ${GAMESV_MODULE}
        DEFINITIONS -DQAGAME
        OUTPUT_DIRECTORY ${BASEGAME}/vm
        INCLUDE_DIRECTORIES ${WIRED_ENGINE_SRC} ${Q3NOW_SRC}/gamesv ${WIRED_ENGINE_SRC}/botlib ${WIRED_ENGINE_SRC}/qcommon
        SOURCES ${GAME_SOURCES_BASEGAME} ${GAME_BINARY_SOURCES})

    add_wasm(${GAMECL_MODULE}_wasm
        OUTPUT_NAME ${GAMECL_MODULE}
        DEFINITIONS -DCGAME
        OUTPUT_DIRECTORY ${BASEGAME}/vm
        INCLUDE_DIRECTORIES ${WIRED_ENGINE_SRC} ${Q3NOW_SRC}/gamecl ${Q3NOW_SRC}/gamesv ${WIRED_ENGINE_SRC}/qcommon
        SOURCES ${CGAME_SOURCES_BASEGAME} ${CGAME_BINARY_SOURCES})

endif()
