// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

vec3 wired_iqm_light(vec3 base, uint flags, vec3 n, vec3 v, vec3 orm,
		vec3 grid, vec3 x, vec3 y, vec3 z) {
	vec3 ambient = vec3(1.0), direct = vec3(0.0);
	if ((flags & 1u) != 0u) {
		ambient = max(grid,vec3(0));
		direct = max(x*n.x+y*n.y+z*n.z,vec3(0));
		if ((flags & 4u) != 0u) {
			direct = wired_iqm_linear(clamp(ambient+direct,0.0,1.0));
			ambient = wired_iqm_linear(clamp(ambient,0.0,1.0));
			direct -= ambient;
		}
	}
	if ((flags & 131072u) == 0u) return base*(ambient+direct);
	vec3 f0 = mix(vec3(0.04),base,orm.b);
	vec3 lit = (base*(1.0-orm.b)+f0*(1.0-orm.g*0.5))*ambient*orm.r;
	vec3 luma = vec3(0.2126,0.7152,0.0722);
	vec3 l = vec3(dot(x,luma),dot(y,luma),dot(z,luma));
	if (dot(l,l)<=1e-10) return lit;
	l = normalize(l);
	return lit + wired_iqm_brdf(n,v,l,base,orm)*direct;
}
