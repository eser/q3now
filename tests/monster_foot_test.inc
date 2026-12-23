// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// A nine-surface rig with deliberately duplicated X root motion.
enum { FLAT, SLOPE, STEP, WALL, VOID_FLOOR };
static int terrain;
static float wall, rootMotion;

static int joint_fixture(orientation_t *tag, const char *name) {
	AxisClear(tag->axis);
	float y = name[strlen(name)-1] == 'l' ? 5 : -5;
	if (!strcmp(name, "ik_root")) { VectorSet(tag->origin, rootMotion, 0, 0); }
	else if (!strncmp(name, "ik_hip_", 7)) { VectorSet(tag->origin, rootMotion, y, 0); }
	else if (!strncmp(name, "ik_knee_", 8)) { VectorSet(tag->origin, rootMotion+5, y, -11); }
	else if (!strncmp(name, "ik_ankle_", 9)) { VectorSet(tag->origin, rootMotion, y, -22); }
	else if (!strncmp(name, "ik_sole_", 8)) { VectorSet(tag->origin, rootMotion, y, -24); }
	else return 0;
	return 1;
}

static float ground(float x, float y) {
	return terrain == SLOPE ? 0.2f*x + 0.1f*y : terrain == STEP && x >= 24 ? 12 : 0;
}

void CG_Trace(trace_t *tr, const vec3_t start, const vec3_t mins, const vec3_t maxs,
              const vec3_t end, int skip, int mask) {
	memset(tr, 0, sizeof(*tr));
	tr->fraction = 1;
	VectorCopy(end, tr->endpos);
	if (maxs) {
		if (terrain == WALL && end[0]+maxs[0] > wall) {
			tr->fraction = Com_Clamp(0, 1, (wall-maxs[0]-start[0]) / (end[0]-start[0]));
			tr->endpos[0] = wall-maxs[0];
		}
		return;
	}
	if (start[2] == end[2]) {
		if (terrain == STEP && start[0] < 24 && end[0] >= 24) {
			tr->fraction = (24 - start[0]) / (end[0] - start[0]);
			tr->endpos[0] = 23.99f;
		}
		return;
	}
	float z = ground(end[0], end[1]);
	if (terrain == VOID_FLOOR || z < end[2] || z >= start[2]) return;
	tr->fraction = (start[2]-z)/(start[2]-end[2]);
	tr->entityNum = ENTITYNUM_WORLD;
	tr->endpos[2] = z;
	VectorSet(tr->plane.normal, terrain == SLOPE ? -0.2f : 0, terrain == SLOPE ? -0.1f : 0, 1);
	VectorNormalize(tr->plane.normal);
}

static int foot_test(void) {
	centity_t cent = {0};
	clientInfo_t ci = {.bodyModel = 7, .iqmFootRig = qtrue};
	entityState_t *s = &cent.currentState;
	s->solid = 16 | (24<<8) | (64<<16);
	s->groundEntityNum = ENTITYNUM_WORLD;
	s->legsAnim = MANIM_WALK;
	s->pos.trType = TR_LINEAR_STOP;
	float slip = 0, error = 0;
	int contacts = 0;
	vec3_t previous[2] = {{0}};
	for (terrain = FLAT; terrain <= VOID_FLOOR; ++terrain) {
		cent.feet = (wired_feet_t){0};
		wall = 4;
		for (int n = 0; n <= 96; ++n) {
			cg.time = 1000 + n*16;
			float x = terrain == WALL ? 0 : n*0.5f;
			rootMotion = 3 * sinf(n * 0.13f);
			VectorSet(cent.lerpOrigin, x, 0, ground(x+16,16)+24);
			vec3_t original;
			VectorCopy(cent.lerpOrigin, original);
			entityState_t before = *s;
			int last = cent.feet.planted;
			refEntity_t parts[3] = {0};
			for (int i=0;i<3;++i) AxisClear(parts[i].axis);
			draws = 0;
			CHECK(wired_iqm_parts(&cent, &ci, parts, parts+1, parts+2, 0, 0, qtrue));
			CHECK(draws == 9 && !memcmp(s, &before, sizeof(*s)));
			CHECK(VectorCompare(cent.lerpOrigin, original));
			orientation_t root;
			joint_fixture(&root, "ik_root");
			vec3_t world;
			wired_basis_point(parts, root.origin, world);
			CHECK(fabsf(world[0]-x) < 0.001f);
			if (terrain == VOID_FLOOR) {
				CHECK(!cent.feet.planted);
				continue;
			}
			for (int i=0;i<2;++i) {
				orientation_t sole;
				joint_fixture(&sole, i ? "ik_sole_r" : "ik_sole_l");
				vec3_t foot;
				wired_basis_point(&submitted[5+3*i], sole.origin, foot);
				if (terrain == WALL) CHECK(foot[0] < wall);
				if (terrain == SLOPE) {
					const float *normal = submitted[5+3*i].axis[2];
					CHECK(fabsf(normal[0] + 0.2f*normal[2]) < 0.001f);
					CHECK(fabsf(normal[1] + 0.1f*normal[2]) < 0.001f);
				}
				// Adjacent surfaces must meet at the same joint after solving.
				for (int j=0;j<2;++j) {
					orientation_t joint;
					const char *knees[] = {"ik_knee_l", "ik_knee_r"};
					const char *ankles[] = {"ik_ankle_l", "ik_ankle_r"};
					joint_fixture(&joint, j ? ankles[i] : knees[i]);
					vec3_t a, b;
					wired_basis_point(&submitted[3+3*i+j], joint.origin, a);
					wired_basis_point(&submitted[4+3*i+j], joint.origin, b);
					CHECK(Distance(a,b) < 0.001f);
				}
				if (!(cent.feet.planted & (1<<i))) continue;
				++contacts;
				error = fmaxf(error, fabsf(foot[2]-ground(foot[0],foot[1])));
				if (last & (1<<i)) slip = fmaxf(slip, Distance(previous[i], foot));
				VectorCopy(foot, previous[i]);
			}
		}
	}
	printf("IK %d stance samples, max slip %.6f, contact error %.6f\n", contacts, slip, error);
	CHECK(contacts >= 380 && slip < 0.001f && error < 0.001f);

	// Airborne actors keep their root correction and release both anchors.
	s->groundEntityNum = ENTITYNUM_NONE;
	cent.feet.planted = 3;
	refEntity_t air[3] = {0};
	for (int i=0;i<3;++i) AxisClear(air[i].axis);
	draws = 0;
	CHECK(wired_iqm_parts(&cent, &ci, air, air+1, air+2, 0, 0, qtrue));
	CHECK(!cent.feet.planted && fabsf(air->origin[0] + rootMotion - cent.lerpOrigin[0]) < 0.001f);
	// The forward-sampled marker lands immediately at the server event.
	wired_body_anims_t body = {0};
	ci.iqmModel = qtrue;
	variant = 1;
	wired_bind_body(&body, "fixture", &ci);
	s->legsAnim = MANIM_ATTACK;
	s->time = cg.time;
	s->frame = 85;
	s->time2 = 85;
	refEntity_t part = {0};
	CHECK(wired_bound_part(&cent, &body, &part));
	CHECK(part.oldframe == 44 && part.backlerp == 1);
	cg.time += 50;
	CHECK(wired_bound_part(&cent, &body, &part));
	CHECK(part.oldframe > 44 && part.frame <= 56);
	cg.time = s->time;
	vec3_t dir = {1,0,0};
	terrain = FLAT;
	CHECK(wired_attack_lean(&cent, &body, dir) == 8);
	s->frame = 81;
	CHECK(!wired_attack_lean(&cent, &body, dir));
	s->frame = 89;
	CHECK(wired_attack_lean(&cent, &body, dir) < 2);
	terrain = WALL;
	s->frame = 85;
	CHECK(!wired_attack_lean(&cent, &body, dir));
	variant = 0;
	return 0;
}
