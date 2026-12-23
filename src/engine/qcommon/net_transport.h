// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

/*
===========================================================================
net_transport.h — Game transport vtable abstraction

Decouples engine networking from the underlying protocol (QUIC).
All engine code routes sends and receives through transport->* function
pointers. Only src/engine/qcommon/wired/net/wn_transport.c touches picoquic directly.

conn_handle_t
  Opaque 64-bit connection identifier. Replaces netadr_t + NA_QUIC routing.
    CONN_INVALID (0)   — no connection
    1..WN_MAX_CLIENTS  — server-side game-client connection (slot index 1-based)
    CONN_CLIENT        — the single outgoing client connection (non-dedicated only)

reliable_channel_t
  Semantic reliable message channel.

  For QUIC/WebTransport:
    CHAN_SESSION stays on stream 0 for session TLVs.
    Other game-reliable messages use fresh QUIC streams with a tiny
    application header carrying version + semantic channel.
    This keeps stream IDs transport-private and avoids coupling app
    routing to QUIC stream numbering.
===========================================================================
*/
#ifndef NET_TRANSPORT_H
#define NET_TRANSPORT_H

#include "q_shared.h"

typedef uint64_t conn_handle_t;

typedef enum {
	NET_CONNECT_ERROR_NONE = 0,
	NET_CONNECT_ERROR_GENERIC,
	NET_CONNECT_ERROR_AUTH_REFUSED,
	NET_CONNECT_ERROR_SERVER_FULL
} netConnectErrorKind_t;

typedef enum {
	NET_REFUSE_GENERIC = 1,
	NET_REFUSE_AUTH = 2,
	NET_REFUSE_SERVER_FULL = 3
} netRefuseClass_t;
#define CONN_INVALID ((conn_handle_t)0)

typedef enum {
	/* Game Protocol (0x00–0x0F) — engine core */
	CHAN_SESSION            = 0x00, /* Session control TLVs on stream 0                              */
	CHAN_EVENTS             = 0x02, /* srv→cli  Kill, damage, chat, vote (reliable, MessagePack)     */
	CHAN_BOOTSTRAP          = 0x04, /* srv→cli  Configstrings + baselines at connect (reliable)      */
	CHAN_COMMANDS           = 0x06, /* cli→srv  say, callvote, buy — reliable client requests        */
	CHAN_SNAPSHOT_RELIABLE  = 0x08, /* srv→cli  Oversize snapshots on reliable stream (mode 1)       */
	/* 0x0A–0x0F: game protocol expansion (voice, replay, …)                                        */

	/* Content Delivery (0x20–0x2F) */
	CHAN_DOWNLOAD           = 0x20, /* srv→cli  File download blocks (reliable)                      */
	/* 0x22–0x2F: content delivery expansion                                                        */

	/* Observation (0x40–0x4F) — spectator / dashboard */
	CHAN_OBSERVE            = 0x40, /* srv→cli  Observer state push (MessagePack)                    */
	/* 0x42–0x4F: observation expansion                                                             */

	/* Services (0x60–0x6F) — fully independent layers */
	CHAN_MCP                = 0x60, /* bidi  JSON-RPC 2.0, AI coaching, bot control                  */
	/* 0x62–0x6F: services expansion                                                                */
} reliable_channel_t;

typedef enum {
	WN_BOOTSTRAP_MSG_STATE = 1,
} wn_bootstrap_msg_type_t;

typedef enum {
	WN_BOOTSTRAP_SEC_ACK = 1,
	WN_BOOTSTRAP_SEC_SERVER_CMDS = 2,
	WN_BOOTSTRAP_SEC_CONFIGSTRINGS = 3,
	WN_BOOTSTRAP_SEC_BASELINES = 4,
	WN_BOOTSTRAP_SEC_CLIENT_INFO = 5,
	WN_BOOTSTRAP_SEC_CONTENT_MANIFESTS = 6,
} wn_bootstrap_section_t;

typedef enum {
	WN_DOWNLOAD_MSG_BLOCK = 1,
	WN_DOWNLOAD_MSG_ERROR = 2,
} wn_download_msg_type_t;

typedef struct {
	/* ── Lifecycle ──────────────────────────────────────────────── */
	/* shutdown: currently unused; WN_Shutdown owns teardown directly
	 * (chicken-and-egg — `transport` may be NULL at shutdown call time). */
	void          (*shutdown)( void );

	/* frame: called once per server frame from sv_main.c POST-GAME-FRAME phase.
	 * Internal phase ordering (transport-internal invariant, see
	 * src/engine/qcommon/wired/net/wn_transport.c wn_frame impl):
	 *   WN_ProcessTimers → WN_FlushOutbound → WN_SendDatagrams (observer) →
	 *   WN_PushEvents (observer) → WN_TcpFrame (observer) →
	 *   WN_ProcessCommandQueue (control)
	 * Does NOT include WN_ClientFrame — client-side QUIC pump runs from
	 * net_ip.c NET_Event loop on every poll independent of SV. Including it
	 * here would cause double-pump in listen-server mode.
	 * Does NOT include drains (DrainPendingConnects/Ready) — those are
	 * admission machinery that must run after spawn-guard and before game
	 * frame; transport->frame fires after game frame. Drains stay direct in
	 * sv_main.c. */
	void          (*frame)( int msec );

	/* flush_outbound: called from sv_main.c PRE-SPAWN-GUARD position
	 * (sv_main.c:1148). The pre-spawn flush keeps QUIC ACK/keepalive timing
	 * during async spawn phases when gvm is NULL. Distinct from the
	 * flush-inside-frame() that fires after game frame. */
	void          (*flush_outbound)( void );

	/* ── Server ─────────────────────────────────────────────────── */
	void          (*listen)( int port );
	/*
	 * accept_callback: called when a new game-client connection has
	 * completed the QUIC handshake and sent a CONNECT message.
	 * userinfo: the client's info string (from Stream 0 CONNECT payload).
	 * Set to NULL until Phase B wires in SV_OnPlayerConnect.
	 */
	void          (*accept_callback)( conn_handle_t conn, uint64_t allocationId,
	                                const char *userinfo );
	/*
	 * ready_callback: called when a connected game-client sends TLV 0x05 READY,
	 * signalling it has processed the gamestate and is ready to enter the world.
	 * Set to NULL until Phase B2 wires in SV_OnPlayerReady.
	 */
	void          (*ready_callback)( conn_handle_t conn, uint64_t allocationId );
	/* closed_callback invalidates the exact long-lived server-client identity
	 * before a recyclable game handle can be allocated again. */
	void          (*closed_callback)( conn_handle_t conn, uint64_t allocationId );
	/* Complete game-VM admission.  CONNECT parsing only creates a pending
	 * transport session; ACCEPT/REFUSE is emitted here after server policy. */
	void          (*complete_admission)( conn_handle_t conn, qboolean accepted,
	                                    netRefuseClass_t refusalClass );
	void          (*drop_client)( conn_handle_t conn, const char *reason );
	/*
	 * drain_usercmds: called once per server frame to drain all pending
	 * usercmd datagrams from game clients into SV_ClientThink.
	 * For QUIC: reads gc->recv_queue (separate from the client snapshot
	 * queue in wtcl.recv_queue, which is why recv_unreliable cannot be used).
	 * NULL in the static initializer; registered by the server layer after
	 * WN_Init publishes &quic_transport (see sv_init.c).
	 */
	void          (*drain_usercmds)( void );

	/* lookup_by_addr: reverse of get_address_string — given a netadr_t,
	 * return the conn_handle for the matching active connection (or
	 * CONN_INVALID). Used by sv_game.c stat-collection metrics. */
	conn_handle_t (*lookup_by_addr)( const netadr_t *addr );

	/* ── Client ─────────────────────────────────────────────────── */
	conn_handle_t (*connect)( const char *address, int port, const char *userinfo );
	void          (*disconnect)( conn_handle_t conn, const char *reason );

	/* is_connecting: true if a client connection is in handshake or
	 * established state. Pass-through for WN_ClientIsConnecting. */
	qboolean      (*is_connecting)( void );

	/* get_error: read pending connect-phase error string. Copies into
	 * out[outSize] and returns qtrue if an error is pending, qfalse
	 * otherwise. Matches WN_ClientHasError signature. */
	qboolean      (*get_error)( char *out, int outSize,
	                           netConnectErrorKind_t *kind );

	/* clear_error: consume the pending error before disconnect so it isn't
	 * wiped by the disconnect path. */
	void          (*clear_error)( void );

	/* ── Unreliable datagrams — snapshots and usercmds ──────────── */
	void          (*send_unreliable)( conn_handle_t conn, const byte *data, int len );
	qboolean      (*recv_unreliable)( conn_handle_t *conn_out, byte *buf, int *len_out );

	/* ── Reliable streams ───────────────────────────────────────── */
	qboolean      (*send_reliable)( conn_handle_t conn, int channel,
	                                const byte *data, int len );
	qboolean      (*recv_reliable)( conn_handle_t *conn_out, int *channel_out,
	                                byte *buf, int *len_out );

	/* ── Per-connection metrics (from QUIC congestion control) ──── */
	int           (*get_ping)( conn_handle_t conn );       /* RTT ms; -1 = unknown */
	float         (*get_loss)( conn_handle_t conn );       /* 0.0–1.0 */
	int           (*get_bandwidth)( conn_handle_t conn );  /* kbps estimate */
	void          (*get_address_string)( conn_handle_t conn, char *buf, int buflen );
} transport_t;

/*
 * Global transport pointer.  Set to &quic_transport during WN_Init().
 * NULL until the transport is initialized.
 */
extern transport_t *transport;

/* ── Pre-connection packet demux ───────────────────────────────────────────
 *
 * Demuxes route raw incoming UDP packets to the appropriate transport
 * before any conn_handle_t exists.  The transport_t vtable operates on
 * known connections; transport_demux_t operates on raw bytes from recvfrom.
 *
 * Each transport that needs to inspect raw incoming packets registers a
 * transport_demux_t at engine init via Net_RegisterDemux.  NET_GetPacket
 * calls Net_DispatchDemux on every received packet; the first demux that
 * returns qtrue claims the packet — remaining demuxes are not consulted.
 *
 * Implementer is responsible for all internal state-machine advances and
 * outbound flushing.  The demux abstraction never sees those operations.
 */
typedef struct transport_demux_s {
	/* Returns qtrue if this demux consumed the packet.
	 * Returns qfalse if the packet does not belong to this transport.
	 * On qtrue, the caller MUST NOT use the packet further.
	 * data is read-only; the implementation must copy if it needs persistence.
	 */
	qboolean (*try_handle_packet)( const netadr_t *from, const byte *data, int len );

	/* Human-readable name for diagnostics (e.g., "quic"). */
	const char *name;
} transport_demux_t;

#define TRANSPORT_DEMUX_MAX 8

void     Net_RegisterDemux  ( transport_demux_t *demux );
void     Net_UnregisterDemux( transport_demux_t *demux );
qboolean Net_DispatchDemux  ( const netadr_t *from, const byte *data, int len );

#endif /* NET_TRANSPORT_H */
