// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "../qcommon/q_shared.h"
#include "../qcommon/qcommon.h"
#include "q_feats.h"

#include "wired/net/wn_public.h"
LOG_DECLARE_CHANNEL( ch_network, "network" );
LOG_DECLARE_CHANNEL( ch_system, "system" );
// Set to qtrue when any registered demux consumed a packet — tells NET_Event to keep draining
static qboolean net_packetConsumed;

// ── Transport demux registration ───────────────────────────────────────────
static transport_demux_t *s_demuxes[TRANSPORT_DEMUX_MAX];
static int                s_demux_count;

void Net_RegisterDemux( transport_demux_t *demux ) {
	if ( s_demux_count >= TRANSPORT_DEMUX_MAX ) {
		Com_Log( SEV_ERROR, LOG_CH(ch_network),
		         "Net_RegisterDemux: TRANSPORT_DEMUX_MAX exceeded, dropping '%s'\n",
		         demux->name ? demux->name : "(unnamed)" );
		return;
	}
	s_demuxes[s_demux_count++] = demux;
}

void Net_UnregisterDemux( transport_demux_t *demux ) {
	int i;
	for ( i = 0; i < s_demux_count; i++ ) {
		if ( s_demuxes[i] == demux ) {
			memmove( &s_demuxes[i], &s_demuxes[i + 1],
			         ( s_demux_count - i - 1 ) * sizeof( transport_demux_t * ) );
			s_demux_count--;
			return;
		}
	}
}

qboolean Net_DispatchDemux( const netadr_t *from, const byte *data, int len ) {
	int i;
	for ( i = 0; i < s_demux_count; i++ ) {
		if ( s_demuxes[i]->try_handle_packet( from, data, len ) )
			return qtrue;
	}
	return qfalse;
}

// Last sendto error string — written by Sys_SendPacket, polled by WN_ClientFlushOutbound.
// Clear-before-send contract: consumer must call NET_ClearLastSendError() before the send
// loop, then NET_HasLastSendError() after.  No timestamp needed.
static char net_lastSendError[512];

void NET_ClearLastSendError( void ) {
	net_lastSendError[0] = '\0';
}

qboolean NET_HasLastSendError( void ) {
	return net_lastSendError[0] != '\0';
}

const char *NET_LastSendError( void ) {
	return net_lastSendError;
}

#ifdef _WIN32
#	include <winsock2.h>
#	include <ws2tcpip.h>
#	include <iphlpapi.h>
#	if WINVER < 0x501
#		ifdef __MINGW32__
			// wspiapi.h isn't available on MinGW, so if it's
			// present it's because the end user has added it
			// and we should look for it in our tree
#			include "wspiapi.h"
#		else
#			include <wspiapi.h>
#		endif
#	else // WINVER >= 0x501

#if	1	// Windows2000 compatibility
// NOLINTNEXTLINE(readability-duplicate-include) — alternate-branch include vs the WINVER>=0x501 branch above
#		include <ws2tcpip.h>
#		include <wspiapi.h>
#else
#		include <ws2spi.h>
#endif

#endif // WINVER >= 0x501

typedef int socklen_t;
#	ifdef ADDRESS_FAMILY
#		define sa_family_t	ADDRESS_FAMILY
#	else
typedef unsigned short sa_family_t;
#	endif

#	undef EAGAIN
#	undef EADDRNOTAVAIL
#	undef EAFNOSUPPORT
#	undef ECONNRESET

#	define EAGAIN			WSAEWOULDBLOCK
#	define EADDRNOTAVAIL	WSAEADDRNOTAVAIL
#	define EAFNOSUPPORT		WSAEAFNOSUPPORT
#	define ECONNRESET		WSAECONNRESET
typedef u_long	ioctlarg_t;
#	define socketError		WSAGetLastError( )

static WSADATA	winsockdata;
static qboolean	winsockInitialized = qfalse;

#else // !_WIN32

#	if MAC_OS_X_VERSION_MIN_REQUIRED == 1020
		// needed for socklen_t on OSX 10.2
#		define _BSD_SOCKLEN_T_
#	endif

#	include <sys/socket.h>
#	include <errno.h>
#	include <netdb.h>
#	include <netinet/in.h>
#	include <arpa/inet.h>
#	include <net/if.h>
#	include <sys/ioctl.h>
#	include <sys/types.h>
#	include <sys/time.h>
#	include <unistd.h>
#	if !defined(__sun) && !defined(__sgi)
#		include <ifaddrs.h>
#	endif

#	ifdef __sun
#		include <sys/filio.h>
#	endif

typedef int SOCKET;
#	define INVALID_SOCKET		-1
#	define SOCKET_ERROR			-1
#	define closesocket			close
#	define ioctlsocket			ioctl
typedef int	ioctlarg_t;
#	define socketError			errno

#endif

typedef union {
	struct sockaddr_in v4;
	struct sockaddr_in6 v6;
	struct sockaddr_storage ss;
} sockaddr_t;

#pragma pack(push,1)
typedef struct socks5_request_s {
	uint8_t version;
	uint8_t command;
	uint8_t reserved;
	uint8_t addrtype;
	union {
		struct {
			struct in_addr addr;
			uint16_t port;
		} v4;
#if FEAT_IPV6
		struct {
			struct in6_addr addr;
			uint16_t port;
		} v6;
#endif
		byte buffer[64];
	} u;
} socks5_request_t;

typedef union socks5_udp_request_s {
	struct {
		uint8_t reserved[2];
		uint8_t fragnum;
		uint8_t addrtype;
		union {
			struct {
				struct in_addr addr;
				uint16_t port;
				char data[2000];
			} v4;
#if FEAT_IPV6
			struct {
				struct in6_addr addr;
				uint16_t port;
				char data[2000];
			} v6;
#endif
		} u;
	} s;
	char buf[1];
} socks5_udp_request_t;
#pragma pack(pop)


static qboolean usingSocks = qfalse;
static int networkingEnabled = 0;

static cvar_t	*net_enabled;

static cvar_t	*net_socksEnabled;
static cvar_t	*net_socksServer;
static cvar_t	*net_socksPort;
static cvar_t	*net_socksUsername;
static cvar_t	*net_socksPassword;

static cvar_t	*net_ip;
static cvar_t	*net_port;
#if FEAT_IPV6
static cvar_t	*net_ip6;
static cvar_t	*net_mcast6addr;
static cvar_t	*net_mcast6iface;
#endif
static cvar_t	*net_dropsim;

static sockaddr_t socksRelayAddr;

static SOCKET	ip_socket = INVALID_SOCKET;
static SOCKET	socks_socket = INVALID_SOCKET;

#if FEAT_IPV6
static SOCKET	ip6_socket = INVALID_SOCKET;
static SOCKET	multicast6_socket = INVALID_SOCKET;

// Keep track of currently joined multicast group.
static struct ipv6_mreq curgroup;
// And the currently bound address.
static struct sockaddr_in6 boundto;
#endif

#ifndef IF_NAMESIZE
  #define IF_NAMESIZE 16
#endif

// use an admin local address per default so that network admins can decide on how to handle quake3 traffic.
#define NET_MULTICAST_IP6 "ff04::696f:7175:616b:6533"

#define	MAX_IPS		32

typedef struct
{
	char ifname[IF_NAMESIZE];

	netadrtype_t type;
	sa_family_t family;
	sockaddr_t addr;
	sockaddr_t netmask;
} nip_localaddr_t;

static nip_localaddr_t localIP[MAX_IPS];
static int numIP;

static void	NET_Restart_f( void );

//=============================================================================


/*
====================
NET_ErrorString
====================
*/
static char *NET_ErrorString( void ) {
#ifdef _WIN32
	//FIXME: replace with FormatMessage?
	switch( socketError ) {
		case WSAEINTR: return "WSAEINTR";
		case WSAEBADF: return "WSAEBADF";
		case WSAEACCES: return "WSAEACCES";
		case WSAEDISCON: return "WSAEDISCON";
		case WSAEFAULT: return "WSAEFAULT";
		case WSAEINVAL: return "WSAEINVAL";
		case WSAEMFILE: return "WSAEMFILE";
		case WSAEWOULDBLOCK: return "WSAEWOULDBLOCK";
		case WSAEINPROGRESS: return "WSAEINPROGRESS";
		case WSAEALREADY: return "WSAEALREADY";
		case WSAENOTSOCK: return "WSAENOTSOCK";
		case WSAEDESTADDRREQ: return "WSAEDESTADDRREQ";
		case WSAEMSGSIZE: return "WSAEMSGSIZE";
		case WSAEPROTOTYPE: return "WSAEPROTOTYPE";
		case WSAENOPROTOOPT: return "WSAENOPROTOOPT";
		case WSAEPROTONOSUPPORT: return "WSAEPROTONOSUPPORT";
		case WSAESOCKTNOSUPPORT: return "WSAESOCKTNOSUPPORT";
		case WSAEOPNOTSUPP: return "WSAEOPNOTSUPP";
		case WSAEPFNOSUPPORT: return "WSAEPFNOSUPPORT";
		case WSAEAFNOSUPPORT: return "WSAEAFNOSUPPORT";
		case WSAEADDRINUSE: return "WSAEADDRINUSE";
		case WSAEADDRNOTAVAIL: return "WSAEADDRNOTAVAIL";
		case WSAENETDOWN: return "WSAENETDOWN";
		case WSAENETUNREACH: return "WSAENETUNREACH";
		case WSAENETRESET: return "WSAENETRESET";
		case WSAECONNABORTED: return "WSAECONNABORTED";
		case WSAECONNRESET: return "WSAECONNRESET";
		case WSAENOBUFS: return "WSAENOBUFS";
		case WSAEISCONN: return "WSAEISCONN";
		case WSAENOTCONN: return "WSAENOTCONN";
		case WSAESHUTDOWN: return "WSAESHUTDOWN";
		case WSAETOOMANYREFS: return "WSAETOOMANYREFS";
		case WSAETIMEDOUT: return "WSAETIMEDOUT";
		case WSAECONNREFUSED: return "WSAECONNREFUSED";
		case WSAELOOP: return "WSAELOOP";
		case WSAENAMETOOLONG: return "WSAENAMETOOLONG";
		case WSAEHOSTDOWN: return "WSAEHOSTDOWN";
		case WSASYSNOTREADY: return "WSASYSNOTREADY";
		case WSAVERNOTSUPPORTED: return "WSAVERNOTSUPPORTED";
		case WSANOTINITIALISED: return "WSANOTINITIALISED";
		case WSAHOST_NOT_FOUND: return "WSAHOST_NOT_FOUND";
		case WSATRY_AGAIN: return "WSATRY_AGAIN";
		case WSANO_RECOVERY: return "WSANO_RECOVERY";
		case WSANO_DATA: return "WSANO_DATA";
		default: return "NO ERROR";
	}
#else
	return strerror(socketError);
#endif
}


static void NetadrToSockadr( const netadr_t *a, sockaddr_t *s ) {
	switch ( a->type ) {
		case NA_BROADCAST:
			s->v4.sin_family = AF_INET;
			s->v4.sin_port = a->port;
			s->v4.sin_addr.s_addr = INADDR_BROADCAST;
			break;
		case NA_IP:
		case NA_QUIC:
			s->v4.sin_family = AF_INET;
			memcpy( &s->v4.sin_addr.s_addr, a->ipv._4, sizeof( s->v4.sin_addr.s_addr ) );
			s->v4.sin_port = a->port;
			break;
#if FEAT_IPV6
		case NA_IP6:
		case NA_QUIC6:
			s->v6.sin6_family = AF_INET6;
			memcpy( &s->v6.sin6_addr, a->ipv._6, sizeof( s->v6.sin6_addr ) );
			s->v6.sin6_port = a->port;
			s->v6.sin6_scope_id = a->scope_id;
			break;
		case NA_MULTICAST6:
			s->v6.sin6_family = AF_INET6;
			s->v6.sin6_addr = curgroup.ipv6mr_multiaddr;
			s->v6.sin6_port = a->port;
			break;
#endif
		default:
			s->v4.sin_family = AF_UNSPEC;
			s->v4.sin_port = 0;
			s->v4.sin_addr.s_addr = INADDR_ANY;
			break;
	}
}


static void SockadrToNetadr( const sockaddr_t *s, netadr_t *a ) {
	if ( s->ss.ss_family == AF_INET ) {
		a->type = NA_IP;
		memcpy( a->ipv._4, &s->v4.sin_addr.s_addr, sizeof( a->ipv._4 ) );
		a->port = s->v4.sin_port;
	}
#if FEAT_IPV6
	else if ( s->ss.ss_family == AF_INET6 ) {
		a->type = NA_IP6;
		memcpy( a->ipv._6, &s->v6.sin6_addr, sizeof( a->ipv._6 ) );
		a->port = s->v6.sin6_port;
		a->scope_id = (uint32_t)s->v6.sin6_scope_id;
	}
#endif
}


static const struct addrinfo *SearchAddrInfo( const struct addrinfo *hints, sa_family_t family )
{
	while ( hints )
	{
		if ( hints->ai_family == family )
			return hints;

		hints = hints->ai_next;
	}

	return NULL;
}


/*
=============
gai_error_str

wrapper over gai_strerror() to describe common error code(s)
because in-game console can't properly render non-ascii characters
on systems with locales other than US/UK
=============
*/
static const char *gai_error_str( int ecode )
{
	switch ( ecode )
	{
		case EAI_NONAME:
			return "Unknown host.";
		default:
			return gai_strerror( ecode );
	}
}


/*
=============
Sys_StringToSockaddr
=============
*/
static qboolean Sys_StringToSockaddr( const char *s, sockaddr_t *sadr, int sadr_len, sa_family_t family, int type )
{
	struct addrinfo *res = NULL;

	memset( sadr, 0x0, sadr_len );
	struct addrinfo hint = {0};

	hint.ai_family = family;
	hint.ai_socktype = type;

	int retval = getaddrinfo( s, NULL, &hint, &res );

	if ( retval == 0 )
	{
		const struct addrinfo *search = NULL;

		if ( family == AF_UNSPEC )
		{
			// Decide here and now which protocol family to use
#if FEAT_IPV6
			if ( net_enabled->integer & NET_PRIOV6 )
			{
				if ( net_enabled->integer & NET_ENABLEV6 )
					search = SearchAddrInfo( res, AF_INET6 );

				if ( !search && ( net_enabled->integer & NET_ENABLEV4 ) )
					search = SearchAddrInfo( res, AF_INET );
			}
			else
#endif
			{
				if ( net_enabled->integer & NET_ENABLEV4 )
					search = SearchAddrInfo( res, AF_INET );
#if FEAT_IPV6
				if ( !search && ( net_enabled->integer & NET_ENABLEV6 ) )
					search = SearchAddrInfo( res, AF_INET6 );
#endif
			}
		}
		else
			search = SearchAddrInfo( res, family );

		if ( search )
		{
			size_t addrlen = MIN( search->ai_addrlen, sadr_len );

			memcpy ( sadr, search->ai_addr, addrlen );
			freeaddrinfo( res );

			return qtrue;
		}
		Com_Log( SEV_INFO, LOG_CH( ch_network ), "%s: Error resolving %s: No address of required type found.\n",
				 __func__, s );
	}
	else
		Com_Log( SEV_INFO, LOG_CH(ch_network), "%s: Error resolving %s: %s\n", __func__, s, gai_error_str( retval ) );

	if ( res )
		freeaddrinfo( res );

	return qfalse;
}


/*
=============
Sys_SockaddrToString
=============
*/
static void Sys_SockaddrToString( char *dest, int destlen, const sockaddr_t *input )
{
	socklen_t inputlen;

#if FEAT_IPV6
	if ( input->ss.ss_family == AF_INET6 )
		inputlen = sizeof(struct sockaddr_in6);
	else
#endif
		inputlen = sizeof(struct sockaddr_in);

	if ( getnameinfo( (const struct sockaddr *)input, inputlen, dest, destlen, NULL, 0, NI_NUMERICHOST ) && destlen > 0 )
		*dest = '\0';
}


/*
=============
Sys_StringToAdr
=============
*/
qboolean Sys_StringToAdr( const char *s, netadr_t *a, netadrtype_t family ) {
	sockaddr_t sadr;
	sa_family_t fam;

	switch(family)
	{
		case NA_IP:
			fam = AF_INET;
		break;
#if FEAT_IPV6
		case NA_IP6:
			fam = AF_INET6;
		break;
#endif
		default:
			fam = AF_UNSPEC;
		break;
	}

	if ( !Sys_StringToSockaddr( s, &sadr, sizeof( sadr ), fam, SOCK_DGRAM ) ) {
		return qfalse;
	}

	SockadrToNetadr( &sadr, a );
	return qtrue;
}


/*
===================
NET_CompareBaseAdrMask

Compare without port, and up to the bit number given in netmask.
===================
*/
qboolean NET_CompareBaseAdrMask( const netadr_t *a, const netadr_t *b, unsigned int netmask )
{
	byte *addra, *addrb;

	if (a->type != b->type)
		return qfalse;

	if (a->type == NA_LOOPBACK)
		return qtrue;

	if (a->type == NA_IP || a->type == NA_QUIC)
	{
		addra = (byte *) &a->ipv._4;
		addrb = (byte *) &b->ipv._4;

		if (netmask > 32)
			netmask = 32;
	}
#if FEAT_IPV6
	else if (a->type == NA_IP6 || a->type == NA_QUIC6)
	{
		addra = (byte *) &a->ipv._6;
		addrb = (byte *) &b->ipv._6;

		if (netmask > 128)
			netmask = 128;
	}
#endif
	else
	{
		Com_Log( SEV_INFO, LOG_CH(ch_network), "%s: bad address type\n", __func__);
		return qfalse;
	}

	int curbyte = netmask >> 3;

	if(curbyte && memcmp(addra, addrb, curbyte) != 0)
		return qfalse;

	netmask &= 0x07;
	if(netmask)
	{
		byte cmpmask = (1 << netmask) - 1;
		cmpmask <<= 8 - netmask;

		if((addra[curbyte] & cmpmask) == (addrb[curbyte] & cmpmask))
			return qtrue;
	}
	else
		return qtrue;

	return qfalse;
}


/*
===================
NET_CompareBaseAdr

Compares without the port
===================
*/
qboolean NET_CompareBaseAdr( const netadr_t *a, const netadr_t *b )
{
	return NET_CompareBaseAdrMask( a, b, ~0U );
}


const char *NET_AdrToString( const netadr_t *a )
{
	static char s[NET_ADDRSTRMAXLEN];

	if (a->type == NA_LOOPBACK)
		strcpy( s, "loopback" );
	else if (a->type == NA_BOT)
		strcpy( s, "bot" );
#if FEAT_IPV6
	else if (a->type == NA_IP || a->type == NA_IP6)
#else
	else if (a->type == NA_IP)
#endif
	{
		sockaddr_t sadr;
		NetadrToSockadr( a, &sadr );
		Sys_SockaddrToString( s, sizeof(s), &sadr );
	}
	else if (a->type == NA_QUIC)
	{
		char ipstr[NET_ADDRSTRMAXLEN];
		netadr_t tmp = *a;
		sockaddr_t sadr;
		tmp.type = NA_IP;
		NetadrToSockadr( &tmp, &sadr );
		Sys_SockaddrToString( ipstr, sizeof(ipstr), &sadr );
		Com_sprintf( s, sizeof(s), "wirednet:%s", ipstr );
	}
#if FEAT_IPV6
	else if (a->type == NA_QUIC6)
	{
		char ipstr[NET_ADDRSTRMAXLEN];
		netadr_t tmp = *a;
		sockaddr_t sadr;
		tmp.type = NA_IP6;
		NetadrToSockadr( &tmp, &sadr );
		Sys_SockaddrToString( ipstr, sizeof(ipstr), &sadr );
		Com_sprintf( s, sizeof(s), "wirednet6:%s", ipstr );
	}
#endif

	return s;
}


const char *NET_AdrToStringwPort( const netadr_t *a )
{
	static char s[NET_ADDRSTRMAXLEN];

	if (a->type == NA_LOOPBACK)
		strcpy( s, "loopback" );
	else if (a->type == NA_BOT)
		strcpy( s, "bot" );
	else if(a->type == NA_IP)
		Com_sprintf(s, sizeof(s), "%s:%hu", NET_AdrToString(a), ntohs(a->port));
	else if(a->type == NA_QUIC)
		Com_sprintf(s, sizeof(s), "%s:%hu", NET_AdrToString(a), ntohs(a->port));
#if FEAT_IPV6
	else if(a->type == NA_IP6)
		Com_sprintf(s, sizeof(s), "[%s]:%hu", NET_AdrToString(a), ntohs(a->port));
	else if(a->type == NA_QUIC6)
	{
		char ipstr[NET_ADDRSTRMAXLEN];
		netadr_t tmp = *a;
		sockaddr_t sadr;
		tmp.type = NA_IP6;
		NetadrToSockadr( &tmp, &sadr );
		Sys_SockaddrToString( ipstr, sizeof(ipstr), &sadr );
		Com_sprintf( s, sizeof(s), "wirednet6:[%s]:%hu", ipstr, ntohs(a->port) );
	}
#endif

	return s;
}


qboolean NET_CompareAdr( const netadr_t *a, const netadr_t *b )
{
	if ( !NET_CompareBaseAdr( a, b ) )
		return qfalse;

#if FEAT_IPV6
	if (a->type == NA_IP || a->type == NA_IP6 || a->type == NA_QUIC || a->type == NA_QUIC6)
#else
	if (a->type == NA_IP || a->type == NA_QUIC)
#endif
	{
		if (a->port == b->port)
			return qtrue;
	}
	else
		return qtrue;

	return qfalse;
}


qboolean NET_IsLocalAddress( const netadr_t *adr )
{
	return adr->type == NA_LOOPBACK;
}

/*
==================
NET_IsBrowserOOBPacket

The game transport is QUIC-only, but the server browser still uses the
connectionless getinfo/getstatus request-response protocol.  Keep that
control plane narrowly available without reopening legacy rcon, connect,
disconnect, or sequenced UDP traffic.
==================
*/
static qboolean NET_HasOOBMarker( const byte *data, int length )
{
	return length >= 4 && data[0] == 0xFF && data[1] == 0xFF &&
	       data[2] == 0xFF && data[3] == 0xFF;
}

static qboolean NET_IsBrowserOOBPacket( const byte *data, int length )
{
	static const char *const commands[] = {
		"getinfo",
		"getstatus",
		"getserversResponse",
		"getserversExtResponse",
		"infoResponse",
		"statusResponse",
	};

	if ( !NET_HasOOBMarker( data, length ) )
		return qfalse;

	data += 4;
	length -= 4;

	for ( size_t i = 0; i < ARRAY_LEN( commands ); i++ ) {
		size_t commandLength = strlen( commands[i] );
		qboolean masterResponse = strcmp( commands[i], "getserversResponse" ) == 0 ||
			strcmp( commands[i], "getserversExtResponse" ) == 0;

		if ( length < (int)commandLength || memcmp( data, commands[i], commandLength ) != 0 )
			continue;

		/* Master responses transition directly from the ASCII command token to
		 * binary address records. Bare or whitespace-delimited variants are not
		 * browser control-plane packets and must not pass transport demux. */
		if ( masterResponse ) {
			return length > (int)commandLength &&
			       ( data[commandLength] == '\\' || data[commandLength] == '/' );
		}

		if ( length == (int)commandLength )
			return qtrue;

		switch ( data[commandLength] ) {
			case '\0':
			case '\r':
			case '\n':
			case ' ':
				return qtrue;
			default:
				break;
		}
	}

	return qfalse;
}

//=============================================================================

/*
==================
NET_GetPacket

Receive one packet
==================
*/
static qboolean NET_GetPacket( netadr_t *net_from, msg_t *net_message, const fd_set *fdr )
{
	int 	ret;
	sockaddr_t	from;
	socklen_t	fromlen;
	int		err;

	if(ip_socket != INVALID_SOCKET && FD_ISSET(ip_socket, fdr))
	{
		fromlen = sizeof(from);
		ret = recvfrom( ip_socket, (void *)net_message->data, net_message->maxsize, 0, (struct sockaddr *) &from, &fromlen );

		if (ret == SOCKET_ERROR)
		{
			err = socketError;

			if( err != EAGAIN && err != ECONNRESET )
				Com_Log( SEV_INFO, LOG_CH(ch_network), "NET_GetPacket: %s\n", NET_ErrorString() );
		}
		else
		{
			memset( &from.v4.sin_zero, 0, sizeof( from.v4.sin_zero ) );

			if ( usingSocks && memcmp( &from, &socksRelayAddr, fromlen ) == 0 ) {
				if ( ret < 10 || net_message->data[0] != 0 || net_message->data[1] != 0 || net_message->data[2] != 0 || net_message->data[3] != 1 ) {
					return qfalse;
				}
				net_from->type = NA_IP;
				net_from->ipv._4[0] = net_message->data[4];
				net_from->ipv._4[1] = net_message->data[5];
				net_from->ipv._4[2] = net_message->data[6];
				net_from->ipv._4[3] = net_message->data[7];
				net_from->port = *(uint16_t *)&net_message->data[8];
				net_message->readcount = 10;
			}
			else {
				net_from->type = NA_BAD;
				SockadrToNetadr( &from, net_from );
				net_message->readcount = 0;
			}

			if( ret >= net_message->maxsize ) {
				Com_Log( SEV_INFO, LOG_CH(ch_network), "Oversize packet from %s\n", NET_AdrToString( net_from ) );
				return qfalse;
			}

			// QUIC demux — check first byte AFTER SOCKS header processing.
			// Must check 4-byte Q3 connectionless marker (0xFFFFFFFF) BEFORE
			// single-byte QUIC header check, because both start with 0xFF.
			{
				byte *pkt_data = net_message->data + net_message->readcount;
				int   pkt_len  = ret - net_message->readcount;
				// Skip Q3 connectionless packets (4 bytes of 0xFF)
				if ( NET_IsBrowserOOBPacket( pkt_data, pkt_len ) ) {
					if ( net_message->readcount > 0 ) {
						memmove( net_message->data, pkt_data, pkt_len );
						net_message->readcount = 0;
						net_message->cursize = pkt_len;
					} else {
						net_message->cursize = ret;
					}
					return qtrue;
				} else if ( NET_HasOOBMarker( pkt_data, pkt_len ) ) {
					// Other legacy OOB commands remain disabled.
				} else if ( Net_DispatchDemux( net_from, pkt_data, pkt_len ) ) {
					// Consumed by transport demux — do not process as Netchan
					net_packetConsumed = qtrue;
					return qfalse;
				}
			}

			// UDP game transport is disabled — drop all non-QUIC packets.
			// QUIC rides over this socket; pure Q3/UDP netchan is not accepted.
			return qfalse;
		}
	}

#if FEAT_IPV6
	if(ip6_socket != INVALID_SOCKET && FD_ISSET(ip6_socket, fdr))
	{
		fromlen = sizeof(from);
		ret = recvfrom(ip6_socket, (void *)net_message->data, net_message->maxsize, 0, (struct sockaddr *) &from, &fromlen);

		if (ret == SOCKET_ERROR)
		{
			err = socketError;

			if( err != EAGAIN && err != ECONNRESET )
				Com_Log( SEV_INFO, LOG_CH(ch_network), "NET_GetPacket: %s\n", NET_ErrorString() );
		}
		else
		{
			net_from->type = NA_BAD;
			SockadrToNetadr( &from, net_from );
			net_message->readcount = 0;

			if(ret >= net_message->maxsize)
			{
				Com_Log( SEV_INFO, LOG_CH(ch_network), "Oversize packet from %s\n", NET_AdrToString( net_from ) );
				return qfalse;
			}

			// Transport demux — IPv6 path (same logic as IPv4)
			{
				byte *pkt_data = net_message->data + net_message->readcount;
				int   pkt_len  = ret - net_message->readcount;
				if ( NET_IsBrowserOOBPacket( pkt_data, pkt_len ) ) {
					net_message->cursize = ret;
					return qtrue;
				} else if ( NET_HasOOBMarker( pkt_data, pkt_len ) ) {
					// Other legacy OOB commands remain disabled.
				} else if ( Net_DispatchDemux( net_from, pkt_data, pkt_len ) ) {
					net_packetConsumed = qtrue;
					return qfalse;
				}
			}

			return qfalse;
		}
	}

	if(multicast6_socket != INVALID_SOCKET && multicast6_socket != ip6_socket && FD_ISSET(multicast6_socket, fdr))
	{
		fromlen = sizeof(from);
		ret = recvfrom(multicast6_socket, (void *)net_message->data, net_message->maxsize, 0, (struct sockaddr *) &from, &fromlen);

		if (ret == SOCKET_ERROR)
		{
			err = socketError;

			if( err != EAGAIN && err != ECONNRESET )
				Com_Log( SEV_INFO, LOG_CH(ch_network), "NET_GetPacket: %s\n", NET_ErrorString() );
		}
		else
		{
			net_from->type = NA_BAD;
			SockadrToNetadr( &from, net_from );
			net_message->readcount = 0;

			if(ret >= net_message->maxsize)
			{
				Com_Log( SEV_INFO, LOG_CH(ch_network), "Oversize packet from %s\n", NET_AdrToString( net_from ) );
				return qfalse;
			}

			// Transport demux — multicast6 path (same logic as IPv4/IPv6)
			{
				byte *pkt_data = net_message->data + net_message->readcount;
				int   pkt_len  = ret - net_message->readcount;
				if ( NET_IsBrowserOOBPacket( pkt_data, pkt_len ) ) {
					net_message->cursize = ret;
					return qtrue;
				} else if ( NET_HasOOBMarker( pkt_data, pkt_len ) ) {
					// Other legacy OOB commands remain disabled.
				} else if ( Net_DispatchDemux( net_from, pkt_data, pkt_len ) ) {
					net_packetConsumed = qtrue;
					return qfalse;
				}
			}

			return qfalse;
		}
	}
#endif // FEAT_IPV6

	return qfalse;
}

//=============================================================================


/*
==================
Sys_SendPacket
==================
*/
void Sys_SendPacket( int length, const void *data, const netadr_t *to ) {
	int ret = SOCKET_ERROR;
	sockaddr_t addr;

	if ( to->type == NA_QUIC || to->type == NA_QUIC6 ) {
		WN_SendGamePacketToAddr( to, data, length );
		return;
	}

	switch ( to->type ) {
		case NA_BROADCAST:
		case NA_IP:
#if FEAT_IPV6
		case NA_IP6:
		case NA_MULTICAST6:
#endif
			break;
		default:
			Com_Terminate( TERM_UNRECOVERABLE, "Sys_SendPacket: bad address type %i", to->type );
			return;
	}

#if FEAT_IPV6
	if( (ip_socket == INVALID_SOCKET && to->type == NA_IP) ||
		(ip_socket == INVALID_SOCKET && to->type == NA_BROADCAST) ||
		(ip6_socket == INVALID_SOCKET && to->type == NA_IP6) ||
		(ip6_socket == INVALID_SOCKET && to->type == NA_MULTICAST6) )
		return;

	if (to->type == NA_MULTICAST6 && (net_enabled->integer & NET_DISABLEMCAST))
		return;
#else
	if ( ip_socket == INVALID_SOCKET && ( to->type == NA_IP || to->type == NA_BROADCAST ) )
		return;
#endif

	NetadrToSockadr( to, &addr );

#ifndef NDEBUG
	{
		int forcedErrno = Cvar_VariableIntegerValue( "net_forceSendError" );
		if ( forcedErrno != 0 ) {
			// Synthetic fault injection — one-shot, resets to 0 after firing.
			// Use from console: net_forceSendError 49   (EADDRNOTAVAIL on macOS)
			Q_strncpyz( net_lastSendError,
			            va( "Synthetic fault (net_forceSendError=%d)", forcedErrno ),
			            sizeof( net_lastSendError ) );
			Cvar_Set( "net_forceSendError", "0" );
			Com_Log( SEV_INFO, LOG_CH(ch_network), "Sys_SendPacket: %s\n", net_lastSendError );
			return;
		}
	}
#endif

	if ( usingSocks && to->type == NA_IP ) {
		socks5_udp_request_t cmd;

		if ( length <= sizeof( cmd.s.u.v4.data ) ) {
			cmd.s.reserved[0] = 0;
			cmd.s.reserved[1] = 0;
			cmd.s.fragnum = 0;  // not fragmented
			cmd.s.addrtype = 1; // address type: IPV4
			cmd.s.u.v4.addr.s_addr = addr.v4.sin_addr.s_addr;
			cmd.s.u.v4.port = addr.v4.sin_port;
			memcpy( cmd.s.u.v4.data, data, length );
			ret = sendto( ip_socket, cmd.buf, length + 10, 0, ( struct sockaddr * ) &socksRelayAddr.v4, sizeof( socksRelayAddr.v4 ) );
		}
	}
	else {
		if ( addr.ss.ss_family == AF_INET )
			ret = sendto( ip_socket, data, length, 0, (struct sockaddr *) &addr, sizeof(struct sockaddr_in) );
#if FEAT_IPV6
		else if ( addr.ss.ss_family == AF_INET6 )
			ret = sendto( ip6_socket, data, length, 0, (struct sockaddr *) &addr, sizeof(struct sockaddr_in6) );
#endif
	}

	if( ret == SOCKET_ERROR ) {
		int err = socketError;

		// wouldblock is silent
		if( err == EAGAIN ) {
			return;
		}

		// some PPP links do not allow broadcasts and return an error
		if( ( err == EADDRNOTAVAIL ) && ( to->type == NA_BROADCAST ) ) {
			return;
		}

		Q_strncpyz( net_lastSendError, NET_ErrorString(), sizeof( net_lastSendError ) );
		Com_Log( SEV_INFO, LOG_CH(ch_network), "Sys_SendPacket: %s\n", NET_ErrorString() );
	}
}


//=============================================================================

/*
==================
Sys_IsLANAddress

LAN clients will have their rate var ignored
==================
*/
qboolean Sys_IsLANAddress( const netadr_t *adr ) {
	int		addrsize;
	const byte *compareadr, *comparemask, *compareip;

	if( adr->type == NA_LOOPBACK ) {
		return qtrue;
	}

	if( adr->type == NA_IP || adr->type == NA_QUIC )
	{
		// RFC1918:
		// 10.0.0.0        -   10.255.255.255  (10/8 prefix)
		// 172.16.0.0      -   172.31.255.255  (172.16/12 prefix)
		// 192.168.0.0     -   192.168.255.255 (192.168/16 prefix)
		if(adr->ipv._4[0] == 10)
			return qtrue;
		if(adr->ipv._4[0] == 172 && (adr->ipv._4[1]&0xf0) == 16)
			return qtrue;
		if(adr->ipv._4[0] == 192 && adr->ipv._4[1] == 168)
			return qtrue;

		if(adr->ipv._4[0] == 127)
			return qtrue;
	}
#if FEAT_IPV6
	else if(adr->type == NA_IP6 || adr->type == NA_QUIC6)
	{
		if(adr->ipv._6[0] == 0xfe && (adr->ipv._6[1] & 0xc0) == 0x80)
			return qtrue;
		if((adr->ipv._6[0] & 0xfe) == 0xfc)
			return qtrue;
	}
#endif

	// Now compare against the networks this computer is member of.
	for ( int index = 0; index < numIP; index++ )
	{
		if ( localIP[index].type == adr->type ||
		     (adr->type == NA_QUIC  && localIP[index].type == NA_IP)
#if FEAT_IPV6
		  || (adr->type == NA_QUIC6 && localIP[index].type == NA_IP6)
#endif
		)
		{
			if ( adr->type == NA_IP || adr->type == NA_QUIC )
			{
				compareip = (byte *) &((struct sockaddr_in *) &localIP[index].addr)->sin_addr.s_addr;
				comparemask = (byte *) &((struct sockaddr_in *) &localIP[index].netmask)->sin_addr.s_addr;
				compareadr = adr->ipv._4;

				addrsize = sizeof(adr->ipv._4);
			}
#if FEAT_IPV6
			else if ( adr->type == NA_IP6 || adr->type == NA_MULTICAST6 || adr->type == NA_QUIC6 )
			{
				// TODO? should we check the scope_id here?

				compareip = (byte *) &((struct sockaddr_in6 *) &localIP[index].addr)->sin6_addr;
				comparemask = (byte *) &((struct sockaddr_in6 *) &localIP[index].netmask)->sin6_addr;
				compareadr = adr->ipv._6;

				addrsize = sizeof(adr->ipv._6);
			}
#endif
			else
				continue;

			qboolean differed = qfalse;
			for ( int run = 0; run < addrsize; run++ )
			{
				if ((compareip[run] & comparemask[run]) != (compareadr[run] & comparemask[run]))
				{
					differed = qtrue;
					break;
				}
			}

			if ( !differed )
				return qtrue;
		}
	}

	return qfalse;
}


/*
==================
Sys_ShowIP
==================
*/
void Sys_ShowIP( void ) {
	char addrbuf[NET_ADDRSTRMAXLEN];

	for(int i = 0; i < numIP; i++)
	{
		Sys_SockaddrToString( addrbuf, sizeof(addrbuf), &localIP[i].addr );

		if(localIP[i].type == NA_IP)
			Com_Log( SEV_DEBUG, LOG_CH(ch_network), "IP: %s\n", addrbuf);
#if FEAT_IPV6
		else if(localIP[i].type == NA_IP6)
			Com_Log( SEV_DEBUG, LOG_CH(ch_network), "IP6: %s\n", addrbuf);
#endif
	}
}


//=============================================================================


/*
====================
NET_IPSocket
====================
*/
static SOCKET NET_IPSocket( const char *net_interface, int port, int *err ) {
	SOCKET				newsocket;
	struct sockaddr_in	address;
	ioctlarg_t			_true = 1;

	*err = 0;

	if( net_interface ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "Opening IP socket: %s:%i\n", net_interface, port );
	}
	else {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "Opening IP socket: 0.0.0.0:%i\n", port );
	}

	if( ( newsocket = socket( PF_INET, SOCK_DGRAM, IPPROTO_UDP ) ) == INVALID_SOCKET ) {
		*err = socketError;
		Com_Log( SEV_INFO, LOG_CH(ch_network), "WARNING: NET_IPSocket: socket: %s\n", NET_ErrorString() );
		return newsocket;
	}
	// make it non-blocking
	if( ioctlsocket( newsocket, FIONBIO, &_true ) == SOCKET_ERROR ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "WARNING: NET_IPSocket: ioctl FIONBIO: %s\n", NET_ErrorString() );
		*err = socketError;
		closesocket(newsocket);
		return INVALID_SOCKET;
	}

	// make it broadcast capable
	int i = 1;
	if( setsockopt( newsocket, SOL_SOCKET, SO_BROADCAST, (char *) &i, sizeof(i) ) == SOCKET_ERROR ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "WARNING: NET_IPSocket: setsockopt SO_BROADCAST: %s\n", NET_ErrorString() );
	}

	if( !net_interface || !net_interface[0]) {
		address.sin_family = AF_INET;
		address.sin_addr.s_addr = INADDR_ANY;
	}
	else
	{
		if ( !Sys_StringToSockaddr( net_interface, (sockaddr_t *)&address, sizeof( address ), AF_INET, SOCK_DGRAM ) )
		{
			closesocket( newsocket );
			return INVALID_SOCKET;
		}
	}

	if( port == PORT_ANY ) {
		address.sin_port = 0;
	}
	else {
		address.sin_port = htons( (short)port );
	}

	if( bind( newsocket, (void *)&address, sizeof(address) ) == SOCKET_ERROR ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "WARNING: NET_IPSocket: bind: %s\n", NET_ErrorString() );
		*err = socketError;
		closesocket( newsocket );
		return INVALID_SOCKET;
	}

	return newsocket;
}


/*
====================
NET_IP6Socket
====================
*/
#if FEAT_IPV6
static SOCKET NET_IP6Socket( const char *net_interface, int port, struct sockaddr_in6 *bindto, int *err ) {
	SOCKET				newsocket;
	struct sockaddr_in6	address;
	ioctlarg_t			_true = 1;

	*err = 0;

	if( net_interface )
	{
		// Print the name in brackets if there is a colon:
		if(Q_CountChar(net_interface, ':'))
			Com_Log( SEV_INFO, LOG_CH(ch_network), "Opening IP6 socket: [%s]:%i\n", net_interface, port );
		else
			Com_Log( SEV_INFO, LOG_CH(ch_network), "Opening IP6 socket: %s:%i\n", net_interface, port );
	}
	else
		Com_Log( SEV_INFO, LOG_CH(ch_network), "Opening IP6 socket: [::]:%i\n", port );

	if( ( newsocket = socket( PF_INET6, SOCK_DGRAM, IPPROTO_UDP ) ) == INVALID_SOCKET ) {
		*err = socketError;
		Com_Log( SEV_INFO, LOG_CH(ch_network), "WARNING: NET_IP6Socket: socket: %s\n", NET_ErrorString() );
		return newsocket;
	}

	// make it non-blocking
	if( ioctlsocket( newsocket, FIONBIO, &_true ) == SOCKET_ERROR ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "WARNING: NET_IP6Socket: ioctl FIONBIO: %s\n", NET_ErrorString() );
		*err = socketError;
		closesocket(newsocket);
		return INVALID_SOCKET;
	}

#ifdef IPV6_V6ONLY
	{
		int i = 1;

		// ipv4 addresses should not be allowed to connect via this socket.
		if(setsockopt(newsocket, IPPROTO_IPV6, IPV6_V6ONLY, (char *) &i, sizeof(i)) == SOCKET_ERROR)
		{
			// win32 systems don't seem to support this anyways.
			Com_Log( SEV_DEBUG, LOG_CH(ch_network), "WARNING: NET_IP6Socket: setsockopt IPV6_V6ONLY: %s\n", NET_ErrorString());
		}
	}
#endif

	if( !net_interface || !net_interface[0]) {
		address.sin6_family = AF_INET6;
		address.sin6_addr = in6addr_any;
	}
	else
	{
		if ( !Sys_StringToSockaddr( net_interface, (sockaddr_t *)&address, sizeof(address), AF_INET6, SOCK_DGRAM ) )
		{
			closesocket(newsocket);
			return INVALID_SOCKET;
		}
	}

	if( port == PORT_ANY ) {
		address.sin6_port = 0;
	}
	else {
		address.sin6_port = htons( (short)port );
	}

	if( bind( newsocket, (void *)&address, sizeof(address) ) == SOCKET_ERROR ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "WARNING: NET_IP6Socket: bind: %s\n", NET_ErrorString() );
		*err = socketError;
		closesocket( newsocket );
		return INVALID_SOCKET;
	}

	if(bindto)
		*bindto = address;

	return newsocket;
}


/*
====================
NET_SetMulticast6
Set the current multicast group
====================
*/
static void NET_SetMulticast6( void )
{
	struct sockaddr_in6 addr;

	if ( !*net_mcast6addr->string || !Sys_StringToSockaddr( net_mcast6addr->string, (sockaddr_t *) &addr, sizeof( addr ), AF_INET6, SOCK_DGRAM ) )
	{
		Com_Log( SEV_INFO, LOG_CH(ch_network), "WARNING: NET_JoinMulticast6: Incorrect multicast address given, "
			   "please set cvar %s to a sane value.\n", net_mcast6addr->name);

		Cvar_SetIntegerValue( net_enabled->name, net_enabled->integer | NET_DISABLEMCAST );

		return;
	}

	memcpy(&curgroup.ipv6mr_multiaddr, &addr.sin6_addr, sizeof(curgroup.ipv6mr_multiaddr));

	if(*net_mcast6iface->string)
	{
#ifdef _WIN32
		curgroup.ipv6mr_interface = net_mcast6iface->integer;
#else
		curgroup.ipv6mr_interface = if_nametoindex(net_mcast6iface->string);
#endif
	}
	else
		curgroup.ipv6mr_interface = 0;
}


/*
====================
NET_JoinMulticast
Join an ipv6 multicast group
====================
*/
void NET_JoinMulticast6( void )
{
	if(ip6_socket == INVALID_SOCKET || multicast6_socket != INVALID_SOCKET || (net_enabled->integer & NET_DISABLEMCAST))
		return;

	if(IN6_IS_ADDR_MULTICAST(&boundto.sin6_addr) || IN6_IS_ADDR_UNSPECIFIED(&boundto.sin6_addr))
	{
		// The way the socket was bound does not prohibit receiving multi-cast packets. So we don't need to open a new one.
		multicast6_socket = ip6_socket;
	}
	else
	{
		int err;
		if((multicast6_socket = NET_IP6Socket(net_mcast6addr->string, ntohs(boundto.sin6_port), NULL, &err)) == INVALID_SOCKET)
		{
			// If the OS does not support binding to multicast addresses, like WinXP, at least try with the normal file descriptor.
			multicast6_socket = ip6_socket;
		}
	}

	if(curgroup.ipv6mr_interface)
	{
		if (setsockopt(multicast6_socket, IPPROTO_IPV6, IPV6_MULTICAST_IF,
					(char *) &curgroup.ipv6mr_interface, sizeof(curgroup.ipv6mr_interface)) < 0)
		{
			Com_Log( SEV_INFO, LOG_CH(ch_network), "NET_JoinMulticast6: Couldn't set scope on multicast socket: %s\n", NET_ErrorString());

			if(multicast6_socket != ip6_socket)
			{
				closesocket(multicast6_socket);
				multicast6_socket = INVALID_SOCKET;
				return;
			}
		}
	}

	if (setsockopt(multicast6_socket, IPPROTO_IPV6, IPV6_JOIN_GROUP, (char *) &curgroup, sizeof(curgroup)))
	{
		Com_Log( SEV_INFO, LOG_CH(ch_network), "NET_JoinMulticast6: Couldn't join multicast group: %s\n", NET_ErrorString());

		if(multicast6_socket != ip6_socket)
		{
			closesocket(multicast6_socket);
			multicast6_socket = INVALID_SOCKET;
			return;
		}
	}
}


void NET_LeaveMulticast6( void )
{
	if(multicast6_socket != INVALID_SOCKET)
	{
		if(multicast6_socket != ip6_socket)
			closesocket(multicast6_socket);
		else
			setsockopt(multicast6_socket, IPPROTO_IPV6, IPV6_LEAVE_GROUP, (char *) &curgroup, sizeof(curgroup));

		multicast6_socket = INVALID_SOCKET;
	}
}
#endif // FEAT_IPV6


/*
====================
NET_OpenSocks
====================
*/
static void NET_OpenSocks( int port ) {
	struct sockaddr_in	address;
	int					len;
	unsigned char		buf[4 + 255 * 2];
	socks5_request_t	cmd;

	usingSocks = qfalse;

	Com_Log( SEV_INFO, LOG_CH(ch_network), "Opening connection to SOCKS server.\n" );

	if ( ( socks_socket = socket( AF_INET, SOCK_STREAM, IPPROTO_TCP ) ) == INVALID_SOCKET ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "WARNING: NET_OpenSocks: socket: %s\n", NET_ErrorString() );
		return;
	}

	if ( !Sys_StringToSockaddr( net_socksServer->string, (sockaddr_t*)&address, sizeof( address ), AF_INET, SOCK_STREAM ) ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "WARNING: %s failed\n", __func__ );
		return;
	}

	address.sin_port = htons( net_socksPort->integer );

	if ( connect( socks_socket, ( struct sockaddr * )&address, sizeof( struct sockaddr_in ) ) == SOCKET_ERROR ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "%s: connect: %s\n", __func__, NET_ErrorString() );
		return;
	}

	buf[0] = 5;	// SOCKS version

	if ( *net_socksUsername->string || *net_socksPassword->string ) {
		// rfc1929 - send socks authentication handshake
		buf[1] = 2; // method count
		buf[2] = 0; // method id #00: no authentication
		buf[3] = 2; // method id #02: username/password
		len = 4;
	} else {
		buf[1] = 1; // method count
		buf[2] = 0; // method id #00: no authentication
		len = 3;
	}

	if ( send( socks_socket, (void *)buf, len, 0 ) == SOCKET_ERROR ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "%s: send: %s\n", __func__, NET_ErrorString() );
		return;
	}

	// get the response
	len = recv( socks_socket, (void *)buf, 32, 0 );
	if ( len == SOCKET_ERROR ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "%s: recv: %s\n", __func__, NET_ErrorString() );
		return;
	}
	if ( len != 2 || buf[0] != 5 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "%s: bad auth.method response\n", __func__ );
		return;
	}

	switch ( buf[1] ) {
		case 0: // no authentication
		case 2: // username/password authentication
			break;
		default:
			Com_Log( SEV_INFO, LOG_CH(ch_network), "%s: unsupported auth.method\n", __func__ );
			return;
	}

	// do username/password authentication if needed
	if ( buf[1] == 2 ) {
		// build the request
		int ulen = strlen( net_socksUsername->string );
		int plen = strlen( net_socksPassword->string );
		if ( ulen > 255 ) {
			ulen = 255;
		}
		if ( plen > 255 ) {
			plen = 255;
		}
		buf[0] = 1;		// username/password authentication version
		buf[1] = ulen;
		if ( ulen ) {
			memcpy( &buf[2], net_socksUsername->string, ulen );
		}
		buf[2 + ulen] = plen;
		if ( plen ) {
			memcpy( &buf[3 + ulen], net_socksPassword->string, plen );
		}

		// send it
		if ( send( socks_socket, (void *)buf, 3 + ulen + plen, 0 ) == SOCKET_ERROR ) {
			Com_Log( SEV_INFO, LOG_CH(ch_network), "%s: send: %s\n", __func__, NET_ErrorString() );
			return;
		}

		// get the response
		len = recv( socks_socket, (void *)buf, 64, 0 );
		if ( len == SOCKET_ERROR ) {
			Com_Log( SEV_INFO, LOG_CH(ch_network), "%s: recv: %s\n", __func__, NET_ErrorString() );
			return;
		}
		if ( len != 2 || buf[0] != 1 ) {
			Com_Log( SEV_INFO, LOG_CH(ch_network), "%s: bad auth response\n", __func__ );
			return;
		}
	}

	// send the UDP associate request
	cmd.version = 5;  // SOCKS version
	cmd.command = 3;  // UDP associate
	cmd.reserved = 0; // reserved
	cmd.addrtype = 1; // address type: IPV4
	cmd.u.v4.addr.s_addr = INADDR_ANY;
	cmd.u.v4.port = htons( port );
	if ( send( socks_socket, (void *)&cmd, 10, 0 ) == SOCKET_ERROR ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "%s: send: %s\n", __func__, NET_ErrorString() );
		return;
	}

	// get the response
	len = recv( socks_socket, (void *)&cmd, sizeof( cmd ), 0 );
	if ( len == SOCKET_ERROR ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "%s: recv: %s\n", __func__, NET_ErrorString() );
		return;
	}
	if ( len < 10 || cmd.version != 5 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "%s: bad response\n", __func__ );
		return;
	}

	// check completion code
	if ( cmd.command != 0 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "%s: request denied: %i\n", __func__, cmd.command );
		return;
	}
	if ( cmd.addrtype != 1 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_network), "%s: relay address is not IPV4: %i\n", __func__, cmd.addrtype );
		return;
	}

	memset( &socksRelayAddr, 0, sizeof( socksRelayAddr ) );

	socksRelayAddr.v4.sin_family = AF_INET;
	socksRelayAddr.v4.sin_addr.s_addr = cmd.u.v4.addr.s_addr;
	socksRelayAddr.v4.sin_port = cmd.u.v4.port;

	usingSocks = qtrue;
}


/*
=====================
NET_AddLocalAddress
=====================
*/
static void NET_AddLocalAddress( const char *ifname, const struct sockaddr *addr, const struct sockaddr *netmask )
{
	// only add addresses that have all required info.
	if (!addr || !netmask || !ifname)
		return;

	sa_family_t family = addr->sa_family;

	if(numIP < MAX_IPS)
	{
		int addrlen;
		if(family == AF_INET)
		{
			addrlen = sizeof(struct sockaddr_in);
			localIP[numIP].type = NA_IP;
		}
#if FEAT_IPV6
		else if(family == AF_INET6)
		{
			addrlen = sizeof(struct sockaddr_in6);
			localIP[numIP].type = NA_IP6;
		}
#endif
		else
			return;

		Q_strncpyz(localIP[numIP].ifname, ifname, sizeof(localIP[numIP].ifname));

		localIP[numIP].family = family;

		memcpy(&localIP[numIP].addr, addr, addrlen);
		memcpy(&localIP[numIP].netmask, netmask, addrlen);

		numIP++;
	}
}


#ifndef _WIN32
static void NET_GetLocalAddress( void )
{
	char	hostname[256];
	struct ifaddrs *ifap, *search;

	numIP = 0;

	if ( gethostname( hostname, sizeof( hostname ) ) )
		return;

	Com_Log( SEV_INFO, LOG_CH(ch_network), "Hostname: %s\n", hostname );

	if ( getifaddrs( &ifap ) )
		Com_Log( SEV_INFO, LOG_CH(ch_network), "NET_GetLocalAddress: Unable to get list of network interfaces: %s\n", NET_ErrorString() );
	else
	{
		for( search = ifap; search; search = search->ifa_next )
		{
			// Only add interfaces that are up.
			if ( ifap->ifa_flags & IFF_UP )
				NET_AddLocalAddress( search->ifa_name, search->ifa_addr, search->ifa_netmask );
		}

		freeifaddrs( ifap );

		Sys_ShowIP();
	}
}
#else // _WIN32
static void NET_FindNetMask4( const struct sockaddr *addr, struct sockaddr *netmask ) {
	MIB_IPADDRTABLE *addrTable;
	const struct sockaddr_in *address;
	DWORD result;
	HANDLE heap;
	ULONG size = 0;

	result = GetIpAddrTable( NULL, &size, FALSE );
	if ( result != ERROR_INSUFFICIENT_BUFFER ) {
		return;
	}

	heap = GetProcessHeap();
	if ( heap == NULL ) {
		return;
	}

	addrTable = (MIB_IPADDRTABLE *)HeapAlloc( heap, 0, size );
	if ( addrTable == NULL ) {
		return;
	}

	result = GetIpAddrTable( addrTable, &size, FALSE );
	if ( result != NO_ERROR ) {
		HeapFree( heap, 0, addrTable );
		return;
	}

	address = (const struct sockaddr_in *)addr;
	for ( DWORD i = 0; i < addrTable->dwNumEntries; i++ ) {
		if ( memcmp( &address->sin_addr, &addrTable->table[i].dwAddr, sizeof( IN_ADDR ) ) == 0 ) {
			struct sockaddr_in *output = (struct sockaddr_in *)netmask;
			memcpy( &output->sin_addr, &addrTable->table[i].dwMask, sizeof( IN_ADDR ) );
			break;
		}
	}

	HeapFree( heap, 0, addrTable );
}

static void NET_GetLocalAddress( void ) {
	char	hostname[256];
	struct addrinfo	hint;
	struct addrinfo	*res = NULL;

	numIP = 0;

	if ( gethostname( hostname, sizeof( hostname ) ) == SOCKET_ERROR )
		return;

	Com_Log( SEV_INFO, LOG_CH(ch_network), "Hostname: %s\n", hostname );

	memset(&hint, 0, sizeof(hint));

	hint.ai_family = AF_UNSPEC;
	hint.ai_socktype = SOCK_DGRAM;

	if ( !getaddrinfo( hostname, NULL, &hint, &res ) )
	{
		struct addrinfo *search;
		struct sockaddr_in mask4;
#if FEAT_IPV6
		struct sockaddr_in6 mask6;
#endif

		/* On operating systems where it's more difficult to find out the configured interfaces, we'll just assume a
		 * netmask with all bits set. */

		memset(&mask4, 0, sizeof(mask4));
		mask4.sin_family = AF_INET;
		memset(&mask4.sin_addr.s_addr, 0xFF, sizeof(mask4.sin_addr.s_addr));

#if FEAT_IPV6
		memset(&mask6, 0, sizeof(mask6));
		mask6.sin6_family = AF_INET6;
		memset(&mask6.sin6_addr, 0xFF, sizeof(mask6.sin6_addr));
#endif

		// add all IPs from returned list.
		for ( search = res; search; search = search->ai_next )
		{
			if ( search->ai_family == AF_INET ) {
				NET_FindNetMask4( search->ai_addr, (struct sockaddr *)&mask4 );
				NET_AddLocalAddress( "", search->ai_addr, (struct sockaddr *)&mask4 );
				continue;
			}
#if FEAT_IPV6
			if ( search->ai_family == AF_INET6 ) {
				NET_AddLocalAddress( "", search->ai_addr, (struct sockaddr *)&mask6 );
			}
#endif
		}

		Sys_ShowIP();
	}

	if ( res )
		freeaddrinfo( res );
}
#endif // _WIN32


/*
====================
NET_OpenIP
====================
*/
static void NET_OpenIP( void ) {
	int		err;

	const int	port = net_port->integer;
	qboolean	v4 = ( net_enabled->integer & NET_ENABLEV4 ) ? qtrue : qfalse;
#if FEAT_IPV6
	qboolean	v6 = ( net_enabled->integer & NET_ENABLEV6 ) ? qtrue : qfalse;
#endif

	NET_GetLocalAddress();

	// One port for both address families (net_port; there is no separate IPv6
	// port).  Scan upward for a port both enabled families can bind, so multiple
	// dedicated servers can start without a net_port each, and so a family never
	// ends up on a different port from the other: with a separate net_port6 that
	// nobody set, every test server bound IPv6 27960 and a local game started
	// meanwhile lost its IPv6 socket to it.  The IPv6 socket is IPV6_V6ONLY, so
	// the two can share the number.  A family the OS does not support
	// (EAFNOSUPPORT) is dropped instead of blocking the scan.
	for ( int i = 0 ; i < 10 ; i++ ) {
		SOCKET		s4 = INVALID_SOCKET;
#if FEAT_IPV6
		SOCKET		s6 = INVALID_SOCKET;
#endif
		qboolean	ok = qtrue;

#if FEAT_IPV6
		if ( v6 ) {
			s6 = NET_IP6Socket( net_ip6->string, port + i, &boundto, &err );
			if ( s6 == INVALID_SOCKET ) {
				if ( err == EAFNOSUPPORT ) {
					v6 = qfalse;
				} else {
					ok = qfalse;
				}
			}
		}
#endif
		if ( ok && v4 ) {
			s4 = NET_IPSocket( net_ip->string, port + i, &err );
			if ( s4 == INVALID_SOCKET ) {
				if ( err == EAFNOSUPPORT ) {
					v4 = qfalse;
				} else {
					ok = qfalse;
				}
			}
		}

		if ( ok ) {
			ip_socket = s4;
#if FEAT_IPV6
			ip6_socket = s6;
#endif
			Cvar_SetIntegerValue( "net_port", port + i );
			if ( ip_socket != INVALID_SOCKET && net_socksEnabled->integer )
				NET_OpenSocks( port + i );
			break;
		}

		// This port is taken for one family: release what bound and try the next.
		if ( s4 != INVALID_SOCKET )
			closesocket( s4 );
#if FEAT_IPV6
		if ( s6 != INVALID_SOCKET )
			closesocket( s6 );
#endif
	}

	// No port in range suits both families: rather than leave the host without
	// a socket, let each family take its own first free port, and say so.
	if ( ip_socket == INVALID_SOCKET
#if FEAT_IPV6
	     && ip6_socket == INVALID_SOCKET
#endif
	   ) {
		int p4 = -1;
#if FEAT_IPV6
		int p6 = -1;
		for ( int i = 0 ; v6 && i < 10 ; i++ ) {
			ip6_socket = NET_IP6Socket( net_ip6->string, port + i, &boundto, &err );
			if ( ip6_socket != INVALID_SOCKET ) { p6 = port + i; break; }
			if ( err == EAFNOSUPPORT ) break;
		}
#endif
		for ( int i = 0 ; v4 && i < 10 ; i++ ) {
			ip_socket = NET_IPSocket( net_ip->string, port + i, &err );
			if ( ip_socket != INVALID_SOCKET ) { p4 = port + i; break; }
			if ( err == EAFNOSUPPORT ) break;
		}
		if ( p4 >= 0 ) {
			Cvar_SetIntegerValue( "net_port", p4 );
			if ( net_socksEnabled->integer )
				NET_OpenSocks( p4 );
		}
#if FEAT_IPV6
		else if ( p6 >= 0 ) {
			Cvar_SetIntegerValue( "net_port", p6 );
		}
		if ( p4 >= 0 && p6 >= 0 && p4 != p6 )
			Com_Log( SEV_WARN, LOG_CH(ch_network), "WARNING: no common free port in %d..%d: IPv4 on %d, IPv6 on %d\n",
				port, port + 9, p4, p6 );
#endif
	}

#if FEAT_IPV6
	if ( ( net_enabled->integer & NET_ENABLEV6 ) && ip6_socket == INVALID_SOCKET )
		Com_Log( SEV_INFO, LOG_CH(ch_network), "WARNING: Couldn't bind to a v6 ip address.\n");
#endif
	if ( ( net_enabled->integer & NET_ENABLEV4 ) && ip_socket == INVALID_SOCKET )
		Com_Log( SEV_INFO, LOG_CH(ch_network), "WARNING: Couldn't bind to a v4 ip address.\n");
}


//===================================================================


/*
====================
NET_GetCvars
====================
*/
static qboolean NET_GetCvars( void ) {

	{
#if FEAT_IPV6
		static const cvarDesc_t d = CVAR_INT( "net_enabled", "7",
			CVAR_LATCH | CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_NORESTART,
			"Networking options, bitmask:\n"
			" 1 - enable IPv4\n"
			" 2 - enable IPv6\n"
			" 4 - prioritize IPv6 connections over IPv4\n"
			" 8 - disable IPv6 multicast",
			0, 0 );
#else
		static const cvarDesc_t d = CVAR_INT( "net_enabled", "1",
			CVAR_LATCH | CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_NORESTART,
			"Networking options, bitmask:\n"
			" 1 - enable IPv4",
			0, 0 );
#endif
		net_enabled = Cvar_Register( &d );
	}

	{
		static const cvarDesc_t d = CVAR_STRING( "net_ip", "0.0.0.0", CVAR_LATCH,
			"Specifies network interface address client should use for outgoing UDP connections using IPv4." );
		net_ip = Cvar_Register( &d );
	}

	{
		static const cvarDesc_t d = CVAR_INT( "net_port", XSTRING(PORT_SERVER),
			CVAR_LATCH | CVAR_NORESTART,
			"The network port to use, for IPv4 and IPv6 alike.",
			0, 65535 );
		net_port = Cvar_Register( &d );
	}

#if FEAT_IPV6
	{
		static const cvarDesc_t d = CVAR_STRING( "net_ip6", "::", CVAR_LATCH,
			"Specifies network interface address client should use for outgoing UDP connections using IPv6." );
		net_ip6 = Cvar_Register( &d );
	}

	// Some cvars for configuring multicast options which facilitates scanning for servers on local subnets.
	{
		static const cvarDesc_t d = CVAR_STRING( "net_mcast6addr", NET_MULTICAST_IP6,
			CVAR_LATCH | CVAR_ARCHIVE | CVAR_NODEFAULT,
			"Multicast address to use for scanning for IPv6 servers on the local network." );
		net_mcast6addr = Cvar_Register( &d );
	}

	{
#ifdef _WIN32
		static const cvarDesc_t d = CVAR_STRING( "net_mcast6iface", "0",
			CVAR_LATCH | CVAR_ARCHIVE | CVAR_NODEFAULT, "Outgoing interface to use for scan." );
#else
		static const cvarDesc_t d = CVAR_STRING( "net_mcast6iface", "",
			CVAR_LATCH | CVAR_ARCHIVE | CVAR_NODEFAULT, "Outgoing interface to use for scan." );
#endif
		net_mcast6iface = Cvar_Register( &d );
	}
#endif // FEAT_IPV6

	{
		static const cvarDesc_t d = CVAR_BOOL( "net_socksEnabled", "0",
			CVAR_LATCH | CVAR_ARCHIVE | CVAR_NODEFAULT,
			"Toggle the use of network socks 5 protocol enabling firewall access (can only be set at initialization time from the OS command line)." );
		net_socksEnabled = Cvar_Register( &d );
	}

	{
		static const cvarDesc_t d = CVAR_STRING( "net_socksServer", "",
			CVAR_LATCH | CVAR_ARCHIVE | CVAR_NODEFAULT,
			"Set the address (name or IP number) of the SOCKS server (firewall machine), NOT a Q3ATEST server (can only be set at initialization time from the OS command line)." );
		net_socksServer = Cvar_Register( &d );
	}

	{
		static const cvarDesc_t d = CVAR_INT( "net_socksPort", "1080",
			CVAR_LATCH | CVAR_ARCHIVE | CVAR_NODEFAULT,
			"Set proxy and/or firewall port, default is 1080 (can only be set at initialization time from the OS command line).",
			0, 65535 );
		net_socksPort = Cvar_Register( &d );
	}

	{
		static const cvarDesc_t d = CVAR_STRING( "net_socksUsername", "",
			CVAR_LATCH | CVAR_ARCHIVE | CVAR_NODEFAULT,
			"Variable holds username for socks firewall. Supports no authentication and username/password authentication method (RFC-1929). It does NOT support GSS-API method (RFC-1961) authentication (can only be set at initialization time from the OS command line)." );
		net_socksUsername = Cvar_Register( &d );
	}

	{
		static const cvarDesc_t d = CVAR_STRING( "net_socksPassword", "",
			CVAR_LATCH | CVAR_ARCHIVE | CVAR_NODEFAULT,
			"Variable holds password for socks firewall access. Supports no authentication and username/password authentication method (RFC-1929). It does NOT support GSS-API method (RFC-1961) authentication (can only be set at initialization time from the OS command line)." );
		net_socksPassword = Cvar_Register( &d );
	}

	{
		static const cvarDesc_t d = CVAR_STRING( "net_dropsim", "", CVAR_TEMP,
			"Simulated packet drops." );
		net_dropsim = Cvar_Register( &d );
	}

	{
		static int s_cached_sum = -1;
		int sum = net_enabled->modificationCount
		        + net_ip->modificationCount
		        + net_port->modificationCount
		        + net_socksEnabled->modificationCount
		        + net_socksServer->modificationCount
		        + net_socksPort->modificationCount
		        + net_socksUsername->modificationCount
		        + net_socksPassword->modificationCount;
#if FEAT_IPV6
		sum += net_ip6->modificationCount
		     + net_mcast6addr->modificationCount
		     + net_mcast6iface->modificationCount;
#endif
		if ( sum != s_cached_sum ) {
			s_cached_sum = sum;
			return qtrue;
		}
		return qfalse;
	}
}


/*
====================
NET_Config
====================
*/
static void NET_Config( qboolean enableNetworking ) {
	qboolean	stop;
	qboolean	start;

	NET_FlushPacketQueue( -99999 );

	// get any latched changes to cvars
	qboolean modified = NET_GetCvars();

	if( !net_enabled->integer ) {
		enableNetworking = qfalse;
	}

	// if enable state is the same and no cvars were modified, we have nothing to do
	if( enableNetworking == networkingEnabled && !modified ) {
		return;
	}

	if( enableNetworking == networkingEnabled ) {
		if( enableNetworking ) {
			stop = qtrue;
			start = qtrue;
		}
		else {
			stop = qfalse;
			start = qfalse;
		}
	}
	else {
		if( enableNetworking ) {
			stop = qfalse;
			start = qtrue;
		}
		else {
			stop = qtrue;
			start = qfalse;
		}
		networkingEnabled = enableNetworking;
	}

	if( stop ) {
		if ( ip_socket != INVALID_SOCKET ) {
			closesocket( ip_socket );
			ip_socket = INVALID_SOCKET;
		}
#if FEAT_IPV6
		if(multicast6_socket != INVALID_SOCKET)
		{
			if(multicast6_socket != ip6_socket)
				closesocket(multicast6_socket);

			multicast6_socket = INVALID_SOCKET;
		}

		if ( ip6_socket != INVALID_SOCKET ) {
			closesocket( ip6_socket );
			ip6_socket = INVALID_SOCKET;
		}
#endif
		if ( socks_socket != INVALID_SOCKET ) {
			closesocket( socks_socket );
			socks_socket = INVALID_SOCKET;
		}

	}

	if( start )
	{
		if ( net_enabled->integer )
		{
			NET_OpenIP();
#if FEAT_IPV6
			NET_SetMulticast6();
#endif
		}
	}
}


/*
====================
NET_Init
====================
*/
void NET_Init( void ) {
#ifdef _WIN32
	int		r;

	r = WSAStartup( MAKEWORD( 2, 0 ), &winsockdata );
	if( r ) {
		COM_WARN( LOG_CH(ch_system), "Winsock initialization failed, returned %d\n", r );
		return;
	}

	winsockInitialized = qtrue;
	Com_Log( SEV_DEBUG, LOG_CH(ch_network), "Winsock Initialized\n" );
#endif

	NET_Config( qtrue );

	Cmd_AddCommand( "net_restart", NET_Restart_f );
}


/*
====================
NET_Shutdown
====================
*/
void NET_Shutdown( void ) {
	if ( !networkingEnabled ) {
		return;
	}

	NET_Config( qfalse );

#ifdef _WIN32
	WSACleanup();
	winsockInitialized = qfalse;
#endif
}


/*
====================
NET_Event

Called from NET_Sleep which uses select() to determine which sockets have seen action.
====================
*/
static void NET_Event( const fd_set *fdr )
{
	byte bufData[ MAX_MSGLEN_BUF ];
	netadr_t from;
	msg_t netmsg;

	while( 1 )
	{
		MSG_Init( &netmsg, bufData, MAX_MSGLEN );

		if ( NET_GetPacket( &from, &netmsg, fdr ) )
		{
			if ( net_dropsim->value > 0.0f && net_dropsim->value <= 100.0f )
			{
				// com_dropsim->value percent of incoming packets get dropped.
				if ( rand() < (int) (((double) RAND_MAX) / 100.0 * (double) net_dropsim->value) )
					continue; // drop this packet
			}

#ifdef HEADLESS
			Com_RunAndTimeServerPacket( &from, &netmsg );
#else
			if ( com_sv_running->integer )
				Com_RunAndTimeServerPacket( &from, &netmsg );
			else
				CL_PacketEvent( &from, &netmsg );
#endif
		}
		else
		{
			// Demux consumed the packet — keep draining, there may be more
			if ( net_packetConsumed ) {
				net_packetConsumed = qfalse;
				continue;
			}
			break;
		}
	}

	/* Pump client QUIC timers (non-dedicated: drive TLS handshake + ACKs) */
#if !defined(HEADLESS)
	CL_PROF(wnframe, WN_ClientFrame());
	/* Poll reliable game streams (bootstrap/downloads/events) */
	CL_PROF(relstr, CL_CheckReliableStreams());
	/* Poll unreliable datagrams (snapshot delivery) */
	CL_PROF(snapdg, CL_CheckSnapshotDatagrams());
#endif
}


#if !defined(HEADLESS)
/*
====================
NET_PumpInmemClient

Drive the client-side recv consumers for the in-memory host on a frame where
select() saw no UDP activity (or there is no socket at all). The QUIC client is
woken by NET_Event on socket readability; the in-memory host produces no UDP
traffic, so without this its bootstrap + snapshot rings — already populated by
the in-process server send path — would never be consumed and the client would
hang in CA_CONNECTING. No-op (single predicate test) when no in-mem client.
====================
*/
static void NET_PumpInmemClient( void )
{
	if ( !WN_HasInmemClient() )
		return;
	WN_ClientFrame();             /* lifecycle (deferred disconnect, etc.) */
	CL_CheckReliableStreams();    /* bootstrap (gamestate) + reliable events */
	CL_CheckSnapshotDatagrams();  /* snapshot delivery */
}
#endif


/*
====================
NET_Sleep

Sleeps msec or until something happens on the network

Returns qfalse on network event or qtrue in all other cases
====================
*/
qboolean NET_Sleep( int timeout )
{
	struct timeval tv;
	fd_set fdr;
	SOCKET highestfd = INVALID_SOCKET;

	if ( timeout < 0 )
		timeout = 0;

	FD_ZERO( &fdr );

	if ( ip_socket != INVALID_SOCKET )
	{
		FD_SET( ip_socket, &fdr );

		highestfd = ip_socket;
	}

#if FEAT_IPV6
	if ( ip6_socket != INVALID_SOCKET )
	{
		FD_SET( ip6_socket, &fdr );

		if ( highestfd == INVALID_SOCKET || ip6_socket > highestfd )
			highestfd = ip6_socket;
	}
#endif

	if ( highestfd == INVALID_SOCKET )
	{
#if !defined(HEADLESS)
		/* In-process-queue: the in-memory host has no socket, so select() is
		 * skipped entirely here — but its bootstrap/snapshot rings still need
		 * draining every frame. Pump the client recv consumers before sleeping. */
		NET_PumpInmemClient();
#endif
#ifdef _WIN32
		// windows ain't happy when select is called without valid FDs
		Sleep( timeout / 1000 );
		return qtrue;
#else
		struct timespec req;
		req.tv_sec = timeout / 1000000;
		req.tv_nsec = ( timeout % 1000000 ) * 1000;
		nanosleep( &req, NULL );
		return qtrue;
#endif
	}

	tv.tv_sec = timeout / 1000000;
	tv.tv_usec = timeout - tv.tv_sec * 1000000;

	int retval = select( highestfd + 1, &fdr, NULL, NULL, &tv );

	if ( retval > 0 ) {
		NET_Event( &fdr );
		return qfalse;
	}

	if ( retval == SOCKET_ERROR ) {
#ifndef _WIN32
		if ( socketError != EINTR )
#endif
		COM_WARN( LOG_CH(ch_system), "Warning: select() syscall failed: %s\n",
			NET_ErrorString() );
	}

#if !defined(HEADLESS)
	/* select() timed out (no UDP activity). In listen-server mode the server's
	 * own UDP socket keeps highestfd valid, so NET_Event above does NOT run on a
	 * quiet frame — the in-memory host's client recv consumers would never fire.
	 * Pump them here. Gated on WN_HasInmemClient so the QUIC path is unchanged. */
	NET_PumpInmemClient();
#endif

	return qtrue;
}


/*
====================
NET_Restart_f
====================
*/
static void NET_Restart_f( void )
{
	NET_Config( qtrue );
}


/*
===========================================================================
Packet send / loopback / OOB / DNS utilities
(moved here from net_chan.c; no netchan framing — pure UDP/loopback plumbing)
===========================================================================
*/

/*
=============================================================================
LOOPBACK BUFFERS FOR LOCAL PLAYER
=============================================================================
*/
#ifndef HEADLESS

#define	MAX_LOOPBACK	32

typedef struct {
	byte	data[MAX_PACKETLEN];
	int		datalen;
} loopmsg_t;

typedef struct {
	loopmsg_t	msgs[MAX_LOOPBACK];
	int			get, send;
} loopback_t;

static loopback_t	loopbacks[2]; /* NS_CLIENT, NS_SERVER */

qboolean NET_GetLoopPacket( netsrc_t sock, netadr_t *net_from, msg_t *net_message )
{
	loopback_t *loop = &loopbacks[sock];

	if ( loop->send - loop->get > MAX_LOOPBACK )
		loop->get = loop->send - MAX_LOOPBACK;

	if ( loop->send - loop->get <= 0 )
		return qfalse;

	int i = loop->get & (MAX_LOOPBACK-1);
	loop->get++;

	memcpy( net_message->data, loop->msgs[i].data, loop->msgs[i].datalen );
	net_message->cursize = loop->msgs[i].datalen;
	memset( net_from, 0, sizeof(*net_from) );
	net_from->type = NA_LOOPBACK;
	return qtrue;
}

static void NET_SendLoopPacket( netsrc_t sock, int length, const void *data )
{
	loopback_t *loop = &loopbacks[sock ^ 1];

	int i = loop->send & (MAX_LOOPBACK-1);
	loop->send++;

	memcpy( loop->msgs[i].data, data, length );
	loop->msgs[i].datalen = length;
}

#endif /* !HEADLESS */

/*
=============================================================================
PACKET DELAY QUEUE
=============================================================================
*/

typedef struct packetQueue_s {
	struct packetQueue_s *next;
	struct packetQueue_s *prev;
	int length;
	byte *data;
	netadr_t to;
	netsrc_t sock;
	int release;
} packetQueue_t;

static packetQueue_t *packetQueue = NULL;

static packetQueue_t *PQ_Remove( packetQueue_t *head, packetQueue_t *item ) {
	if ( item->next != item ) {
		item->next->prev = item->prev;
		item->prev->next = item->next;
	} else {
		item->next = item->prev = NULL;
	}
	return item == head ? item->next : head;
}

static packetQueue_t *PQ_Insert( packetQueue_t *head, packetQueue_t *item ) {
	if ( head ) {
		packetQueue_t *prev = head->prev;
		packetQueue_t *next = head;
		prev->next = item;
		next->prev = item;
		item->prev = prev;
		item->next = next;
		return head;
	}
	item->prev = item->next = item;
	return item;
}

static packetQueue_t *PQ_Process( packetQueue_t *head, const int time_diff ) {
	packetQueue_t *item = head;
	int do_break = 0;

	do {
		if ( head == NULL ) break;
		if ( head->prev == item ) do_break = 1;

		int now = Sys_Milliseconds();
		if ( now - item->release >= time_diff ) {
			packetQueue_t *next = item->next;
#ifndef HEADLESS
			if ( item->to.type == NA_LOOPBACK )
				NET_SendLoopPacket( item->sock, item->length, item->data );
			else
#endif
				Sys_SendPacket( item->length, item->data, &item->to );
			head = PQ_Remove( head, item );
			Z_Free( item );
			item = next;
		} else {
			item = item->next;
		}
	} while ( do_break == 0 );

	return head;
}

void NET_QueuePacket( netsrc_t sock, int length, const void *data,
                      const netadr_t *to, int offset )
{
	packetQueue_t *pkt;

	if ( to->type == NA_BOT || to->type == NA_BAD ) return;
	if ( com_timescale->value == 0.0f ) return;
	if ( offset > 999 ) offset = 999;

	pkt = S_Malloc( sizeof(*pkt) + length );
	pkt->data = (byte *)( pkt + 1 );
	memcpy( pkt->data, data, length );
	pkt->length  = length;
	pkt->to      = *to;
	pkt->sock    = sock;
	pkt->release = Sys_Milliseconds() + (int)( (float)offset / com_timescale->value );
	pkt->next    = NULL;

	packetQueue = PQ_Insert( packetQueue, pkt );
}

void NET_FlushPacketQueue( int time_diff ) {
	packetQueue = PQ_Process( packetQueue, time_diff );
}

void NET_SendPacket( netsrc_t sock, int length, const void *data, const netadr_t *to )
{
	if ( to->type == NA_BOT || to->type == NA_BAD ) return;

#ifndef HEADLESS
	if ( sock == NS_CLIENT && cl_packetdelay->integer > 0 ) {
		NET_QueuePacket( sock, length, data, to, cl_packetdelay->integer );
	} else
#endif
	if ( sock == NS_SERVER && sv_packetdelay->integer > 0 ) {
		NET_QueuePacket( sock, length, data, to, sv_packetdelay->integer );
	}
#ifndef HEADLESS
	else if ( to->type == NA_LOOPBACK ) {
		NET_SendLoopPacket( sock, length, data );
	}
#endif
	else {
		Sys_SendPacket( length, data, to );
	}
}

/*
===============
NET_OutOfBandPrint
Sends a text message in an out-of-band datagram
================
*/
void QDECL NET_OutOfBandPrint( netsrc_t sock, const netadr_t *adr,
                                const char *format, ... )
{
	va_list	argptr;
	char	string[MAX_PACKETLEN];

	string[0] = -1; string[1] = -1; string[2] = -1; string[3] = -1;

	va_start( argptr, format );
	int len = vsnprintf( string + 4, sizeof(string) - 4, format, argptr ) + 4;
	va_end( argptr );

	NET_SendPacket( sock, len, string, adr );
}

/*
===============
NET_OutOfBandCompress
Sends a compressed message in an out-of-band datagram
================
*/
void NET_OutOfBandCompress( netsrc_t sock, const netadr_t *adr,
                             const byte *data, int len )
{
	byte	string[MAX_INFO_STRING * 2];
	msg_t	mbuf;

	string[0] = 0xff; string[1] = 0xff; string[2] = 0xff; string[3] = 0xff;
	for ( int i = 0; i < len; i++ )
		string[i + 4] = data[i];

	mbuf.data    = string;
	mbuf.cursize = len + 4;
	Huff_Compress( &mbuf, 12 );

	NET_SendPacket( sock, mbuf.cursize, mbuf.data, adr );
}

/*
=============
NET_StringToAdr
Traps "localhost" for loopback; passes everything else to Sys_StringToAdr.
Returns 0 on failure, 1 if port was given, 2 if port was absent.
=============
*/
int NET_StringToAdr( const char *s, netadr_t *a, netadrtype_t family )
{
	char	base[MAX_STRING_CHARS], *search;
	char	*port = NULL;

	if ( !strcmp( s, "localhost" ) ) {
		memset( a, 0, sizeof(*a) );
		a->type = NA_LOOPBACK;
		a->port = BigShort( PORT_SERVER );
		return 2;
	}

	Q_strncpyz( base, s, sizeof(base) );

	if ( *base == '[' || Q_CountChar( base, ':' ) > 1 ) {
		/* IPv6 */
		search = strchr( base, ']' );
		if ( search ) {
			*search = '\0';
			search++;
			if ( *search == ':' ) port = search + 1;
		}
		search = ( *base == '[' ) ? base + 1 : base;
	} else {
		port = strchr( base, ':' );
		if ( port ) { *port = '\0'; port++; }
		search = base;
	}

	if ( !Sys_StringToAdr( search, a, family ) ) {
		a->type = NA_BAD;
		return 0;
	}

	if ( port ) {
		a->port = BigShort( (short)atoi( port ) );
		return 1;
	}
	a->port = BigShort( PORT_SERVER );
	return 2;
}
