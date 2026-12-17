// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef WIRED_RENDER_IQM_MATERIAL_H
#define WIRED_RENDER_IQM_MATERIAL_H

#include <string.h>

// A complete set is opt-in. Never reinterpret a legacy diffuse map as data.
static inline int wired_iqm_maps( const char *base, char normal[MAX_QPATH], char orm[MAX_QPATH] ) {
	const char suffix[] = "_basecolor.png";
	size_t length = strlen(base);
	if ( length >= MAX_QPATH || length <= sizeof(suffix)-1 ) return 0;
	length -= sizeof(suffix)-1;
	if ( strcmp(base+length,suffix) ) return 0;
	memcpy(normal,base,length);
	memcpy(orm,base,length);
	memcpy(normal+length,"_normal.png",sizeof("_normal.png"));
	memcpy(orm+length,"_orm.png",sizeof("_orm.png"));
	return 1;
}
#endif
