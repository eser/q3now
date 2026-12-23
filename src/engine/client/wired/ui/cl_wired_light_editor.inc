// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// The canvas and input both use WiredUI's physical pixel coordinates.
static struct {
	wiredLightSnapshot_t scene;
	int selected, drag, confirm;
	float startX, startY, depth;
	vec3_t start;
	const char *message;
	qboolean ready;
} le;

static const vec4_t lePanel = {.065f,.065f,.094f,.97f}, leLine = {.22f,.22f,.29f,1},
	leText = {.95f,.94f,.96f,1}, leMuted = {.68f,.68f,.76f,1}, leAccent = {.97f,.34f,.22f,1};

static float le_scale(void) {
	return fminf(WiredUI_GetDpiScale(),fminf(cls.glconfig.vidWidth/760.f,cls.glconfig.vidHeight/620.f));
}

static float le_left(void) { return cls.glconfig.vidWidth-310*le_scale(); }

static qboolean le_inside(float x,float y,float w,float h) {
	return wui_cursorX>=x && wui_cursorY>=y && wui_cursorX<x+w && wui_cursorY<y+h;
}

static void le_label(float x,float y,float size,const char *text,const vec4_t color,int align) {
	Text_Draw(text,x,y,FONT_UI,size*le_scale(),color,align,WIRED_TEXT_CENTER_Y);
}

static void le_button(float x,float y,float width,const char *text,qboolean primary) {
	float s=le_scale();
	qboolean hover=le_inside(x,y,width,34*s);
	WUI_FillRect(x,y,width,34*s,hover || primary ? leAccent : leLine);
	le_label(x+width/2,y+17*s,14,text,leText,TEXT_ALIGN_CENTER);
}

static qboolean le_valid(int id) {
	return id>=0 && id<le.scene.count && !le.scene.deleted[id];
}

static void le_cycle(int dir) {
	for (int i=0;i<le.scene.count;i++) {
		le.selected=(le.selected+dir+le.scene.count)%le.scene.count;
		if (le_valid(le.selected)) return;
	}
	le.selected=-1;
}

static qboolean le_access(int argc,const char *const *args) {
	return clientActiveApp && clientActiveApp->state==CA_ACTIVE && re.LightEditor &&
		re.LightEditor(&le.scene,argc,args);
}

static void wired_light_open(void) {
	memset(&le,0,sizeof(le));
	le.selected=-1;
	le.ready=le_access(0,NULL);
	if (le.ready) le_cycle(1);
}

static qboolean le_edit(const char *verb,const float *v,int n) {
	char numbers[7][32], id[16];
	const char *args[8]={verb};
	int count=1;
	qboolean create=!strcmp(verb,"create");
	int target=le.selected;
	if (create) {
		target=0;
		while (le_valid(target)) ++target;
	} else if (strcmp(verb,"reload")) {
		Com_sprintf(id,sizeof(id),"%d",target);
		args[count++]=id;
	}
	for (int i=0;i<n;i++) {
		Com_sprintf(numbers[i],sizeof(numbers[i]),"%.9g",v[i]);
		args[count++]=numbers[i];
	}
	if (!le_access(count,args)) {
		le.message="Edit failed";
		return qfalse;
	}
	le.selected=target;
	if (!le_valid(target)) { le.selected=-1; le_cycle(1); }
	le.message="Unsaved changes";
	return qtrue;
}

static void le_save(void) {
	const size_t capacity=256*(WIRED_LIGHT_LIMIT+1);
	char *buf=malloc(capacity);
	le.message="Save failed";
	if (!buf) return;
	size_t used=snprintf(buf,capacity,"{\"classname\" \"worldspawn\"}\n");
	int selected=0;
	for (int i=0;i<le.scene.count;i++) {
		if (!le_valid(i)) continue;
		if (i<le.selected) ++selected;
		const wiredStaticLight_t *l=le.scene.lights+i;
		int n=snprintf(buf+used,capacity-used,
			"{\"classname\" \"light\" \"origin\" \"%.9g %.9g %.9g\" \"_color\" \"%.9g %.9g %.9g\" \"light\" \"%.9g\"}\n",
			l->pos[0],l->pos[1],l->pos[2],l->color[0],l->color[1],l->color[2],l->power);
		if (n<0 || (size_t)n>=capacity-used) { free(buf); return; }
		used+=n;
	}
	if (wired_fs_publish(le.scene.path,buf,used)) {
		void *check=NULL;
		int bytes=FS_ReadFile(le.scene.path,&check);
		qboolean matches=check && bytes==(int)used && !memcmp(buf,check,used);
		if (check) FS_FreeFile(check);
		if (matches && le_edit("reload",NULL,0)) {
			le.selected=le_valid(selected)?selected:-1;
#ifdef __EMSCRIPTEN__
			le.message="Saved to browser VFS";
#else
			le.message="Saved";
#endif
		} else le.message="Saved but reload failed";
	}
	free(buf);
}

static float le_focal(int axis) {
	wiredLightView_t *v=&le.scene.view;
	float fov=axis?v->fovY:v->fovX;
	return (axis?v->height:v->width)*.5f/tanf(fov*.00872664626f);
}

static float le_project(int id,float *x,float *y) {
	wiredLightView_t *v=&le.scene.view;
	vec3_t rel;
	VectorSubtract(le.scene.lights[id].pos,v->origin,rel);
	float depth=DotProduct(rel,v->axis[0]);
	if (depth<1 || v->fovX<=0 || v->fovY<=0) return 0;
	*x=v->x+v->width*.5f-le_focal(0)*DotProduct(rel,v->axis[1])/depth;
	*y=v->y+v->height*.5f-le_focal(1)*DotProduct(rel,v->axis[2])/depth;
	return *x>=0 && *x<le_left() && *y>=0 && *y<cls.glconfig.vidHeight ? depth : 0;
}

static int le_pick(void) {
	float best=14*le_scale(),nearest=1e9f;
	int hit=-1;
	for (int i=0;i<le.scene.count;i++) {
		float x,y;
		if (!le_valid(i)) continue;
		float z=le_project(i,&x,&y);
		if (!z) continue;
		float d=hypotf(x-wui_cursorX,y-wui_cursorY);
		if (d<best || (d==best && z<nearest)) { best=d; nearest=z; hit=i; }
	}
	return hit;
}

static qboolean le_available(void) {
	return clientActiveApp && clientActiveApp->state==CA_ACTIVE && re.LightEditor &&
		Cvar_VariableIntegerValue("sv_cheats");
}

static void wired_light_tools(float x,float y,float w,float h,vec4_t color) {
	wiredMenuDef_t *menu=WiredUI_GetActiveMenu();
	if (menu && !Q_stricmp(menu->name,"ingame") && !WiredUI_HasActivePopup() && le_available())
		le_button(cls.glconfig.vidWidth-186*le_scale(),18*le_scale(),168*le_scale(),"Light editor   [L]",qfalse);
}

static void wired_light_canvas(float x,float y,float w,float h,vec4_t color) {
	const float s=le_scale(), left=le_left(), a=left+18*s;
	const char *labels[]={"X","Y","Z","Red","Green","Blue","Power"};
	le.ready=le_access(0,NULL);
	WUI_FillRect(left,0,310*s,cls.glconfig.vidHeight,lePanel);
	WUI_FillRect(left,0,310*s,3*s,leAccent);
	le_label(a,32*s,22,"Light editor",leText,TEXT_ALIGN_LEFT);
	le_button(a+210*s,15*s,64*s,"Esc",qfalse);
	if (!le.ready) {
		le_label(a,90*s,15,"Load a supported map with",leMuted,TEXT_ALIGN_LEFT);
		le_label(a,120*s,15,"sv_cheats 1  /  r_lightCache 1",leText,TEXT_ALIGN_LEFT);
		return;
	}
	if (!le_valid(le.selected)) { le.selected=-1; le_cycle(1); le.drag=0; }
	int hover=le_pick(),total=0;
	for (int i=0;i<le.scene.count;i++) {
		float px,py;
		if (!le_valid(i)) continue;
		++total;
		if (!le_project(i,&px,&py)) continue;
		float r=(i==le.selected?10:6)*s;
		const wiredStaticLight_t *l=le.scene.lights+i;
		vec4_t c={l->color[0],l->color[1],l->color[2],1};
		WUI_FillRect(px-r-s,py-r-s,2*r+2*s,2*r+2*s,lePanel);
		WUI_FillRect(px-r,py-r,2*r,2*r,i==le.selected?leAccent:i==hover?leText:leMuted);
		WUI_FillRect(px-r+2*s,py-r+2*s,2*r-4*s,2*r-4*s,l->power?c:lePanel);
		if (i==hover || i==le.selected)
			le_label(px,py-r-10*s,14,va("#%d",i),leText,TEXT_ALIGN_CENTER);
	}
	le_label(a,65*s,13,va("%d lights   /   %d pages pending",total,le.scene.pending),leMuted,TEXT_ALIGN_LEFT);
	le_button(a,86*s,44*s,"<",qfalse);
	le_button(a+230*s,86*s,44*s,">",qfalse);
	le_label(a+137*s,103*s,17,le.selected<0?"No lights":va("Light #%d",le.selected),leText,TEXT_ALIGN_CENTER);
	if (le_valid(le.selected)) {
		const wiredStaticLight_t *l=le.scene.lights+le.selected;
		for (int i=0;i<7;i++) {
			float row=(148+i*40)*s;
			float val=i<3?l->pos[i]:i<6?l->color[i-3]:l->power;
			le_label(a,row,14,labels[i],leMuted,TEXT_ALIGN_LEFT);
			float frac=i<3?.5f:i<6?fminf(1,val):log1pf(val)/log1pf(1e6f);
			float start=a+60*s;
			vec4_t tint={.35f,.35f,.35f,1};
			if (i>=3 && i<6) tint[i-3]=1;
			WUI_FillRect(start,row-3*s,130*s,6*s,leLine);
			WUI_FillRect(start,row-3*s,130*s*frac,6*s,i>=3 && i<6?tint:leAccent);
			WUI_FillRect(start+(130*frac-3)*s,row-8*s,6*s,16*s,leText);
			le_label(a+274*s,row,13,va(i>=3 && i<6?"%.2f":"%.1f",val),leText,TEXT_ALIGN_RIGHT);
		}
	}
	le_button(a,421*s,132*s,"+ Add",qfalse);
	le_button(a+142*s,421*s,132*s,le.confirm==1?"Delete?":"Delete",qfalse);
	le_button(a,465*s,132*s,le.confirm==2?"Reload?":"Reload",qfalse);
	le_button(a+142*s,465*s,132*s,le.confirm==3?"Replace file?":"Save",qtrue);
	le_label(a,524*s,14,le.message?le.message:"Select a light or add one",leText,TEXT_ALIGN_LEFT);
	le_label(a,552*s,13,"Drag a marker to move it",leMuted,TEXT_ALIGN_LEFT);
	le_label(a,574*s,13,"Drag X, Y, Z for fine adjustment",leMuted,TEXT_ALIGN_LEFT);
	le_label(a,596*s,13,"Wheel to change depth",leMuted,TEXT_ALIGN_LEFT);
}

static qboolean wired_light_mouse(void) {
	wiredMenuDef_t *menu=WiredUI_GetActiveMenu();
	if (!menu || Q_stricmp(menu->name,"lighteditor") || WiredUI_HasActivePopup()) return qfalse;
	if (!le.drag || !le.ready || !le_valid(le.selected)) return qtrue;
	wiredStaticLight_t l=le.scene.lights[le.selected];
	float s=le_scale(), dx=wui_cursorX-le.startX, dy=wui_cursorY-le.startY;
	if (le.drag==8) {
		if (!le.scene.view.width || !le.scene.view.height) return qtrue;
		for (int i=0;i<3;i++)
			l.pos[i]=le.start[i]-le.depth*(dx*le.scene.view.axis[1][i]/le_focal(0)+dy*le.scene.view.axis[2][i]/le_focal(1));
		le_edit("move",l.pos,3);
	} else if (le.drag<=3) {
		int axis=le.drag-1;
		l.pos[axis]=le.start[axis]+dx/s;
		le_edit("move",l.pos,3);
	} else {
		float u=fminf(1,fmaxf(0,((wui_cursorX-le_left())/s-78)/130));
		if (le.drag==7) {
			float power=fminf(1e6f,expm1f(u*log1pf(1e6f)));
			le_edit("power",&power,1);
		} else {
			l.color[le.drag-4]=u;
			le_edit("rgb",l.color,3);
		}
	}
	return qtrue;
}

static qboolean wired_light_key(int key,qboolean down) {
	wiredMenuDef_t *menu=WiredUI_GetActiveMenu();
	if (!menu || WiredUI_HasActivePopup()) return qfalse;
	float s=le_scale();
	if (!Q_stricmp(menu->name,"ingame") && down && (key=='l' ||
		(key==K_MOUSE1 && le_inside(cls.glconfig.vidWidth-186*s,18*s,168*s,34*s))) && le_available()) {
		WiredUI_PushMenu("lighteditor");
		return qtrue;
	}
	if (Q_stricmp(menu->name,"lighteditor")) return qfalse;
	if (!down) {
		if (key==K_MOUSE1) le.drag=0;
		return qtrue;
	}
	float x=(wui_cursorX-le_left())/s-18, y=wui_cursorY/s;
	if (key==K_ESCAPE || key==K_MOUSE2 || (key==K_MOUSE1 && x>=210 && x<274 && y>=15 && y<49)) {
		WiredUI_PopMenu();
		return qtrue;
	}
	if (!le.ready || !le_access(0,NULL)) return qtrue;
	int confirm=le.confirm;
	le.confirm=0;
	if (key==K_LEFTARROW || key==K_RIGHTARROW) le_cycle(key==K_LEFTARROW?-1:1);
	if ((key==K_MWHEELUP || key==K_MWHEELDOWN) && le_valid(le.selected)) {
		vec3_t pos;
		VectorMA(le.scene.lights[le.selected].pos,key==K_MWHEELUP?16:-16,le.scene.view.axis[0],pos);
		le_edit("move",pos,3);
	}
	if (key!=K_MOUSE1) return qtrue;
	le.startX=wui_cursorX;
	le.startY=wui_cursorY;
	le.drag=0;
	if (x < -18) {
		int hit=le_pick();
		if (hit>=0) {
			float px,py;
			le.selected=hit;
			le.depth=le_project(hit,&px,&py);
			VectorCopy(le.scene.lights[hit].pos,le.start);
			le.drag=8;
		}
	} else if (x>=0 && x<274) {
		if (y>=86 && y<120 && (x<44 || x>=230)) le_cycle(x<44?-1:1);
		if (x>=54 && x<=196 && y>=130 && y<406 && le_valid(le.selected)) {
			le.drag=1+(int)((y-130)/40);
			VectorCopy(le.scene.lights[le.selected].pos,le.start);
			if (le.drag>3) wired_light_mouse();
		}
		if (y>=421 && y<455 && x<132 && le.scene.view.width>0) {
			float v[7]={0,0,0,1,.8f,.5f,300};
			VectorMA(le.scene.view.origin,128,le.scene.view.axis[0],v);
			le_edit("create",v,7);
		} else if (y>=421 && y<455 && x>=142 && le_valid(le.selected)) {
			if (confirm==1) le_edit("delete",NULL,0); else le.confirm=1;
		} else if (y>=465 && y<499 && x<132) {
			if (confirm!=2) le.confirm=2;
			else if (le_edit("reload",NULL,0)) le.message="Reloaded";
		} else if (y>=465 && y<499 && x>=142) {
			if (confirm==3) le_save(); else le.confirm=3;
		}
	}
	return qtrue;
}
