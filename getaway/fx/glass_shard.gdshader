// THE GLASS of the getaway (glass owner, getaway/fx/glass.gd): every pane, shard and glazing
// bar of the window in ONE mesh, moved here by one uniform (u_time = story seconds since the
// nose met the glass). Pure: a still at any time draws what a live run draws at that time.
// Model space = window space (getaway/window_plan.gd): +Y up, -Z out of the building.
// Vertex contract (getaway/fx/glass_mesh.gd):
//   VERTEX    offset from the piece's pivot (shards: their centroid; hinged bars: the anchor)
//   NORMAL    a shard edge's outward normal in the pane plane (for the amber rim)
//   COLOR     rgb: the in-place colour (sRGB); a: its fog weight in place
//   UV        x: 0 at the pivot, 1 on the shard's edge; y: 1 if that edge is a crack (0: a pane
//             border, hidden by a bar)
//   UV2       x: mode 0 ballistic, 1 hinge, 2 static; y: story time the crack reaches the vertex
//   CUSTOM0   pivot xyz, release time
//   CUSTOM1   ballistic: velocity xyz (m per story s), spin (rad per story s);
//             hinge: angle max (rad), time constant (s)
//   CUSTOM2   spin / hinge axis xyz; w: flat tone 0..1 between tone_lo and tone_hi (< 0: keep COLOR)
//   CUSTOM3   x: the time the piece across this edge leaves (the hole's edge line from then on);
//             y: creak (s before release the piece sags SAG); z: 1 = crumbles to powder at
//             release instead of flying; w: the story time the whole piece is crazed (< 0: never
//             dimmed nor crazed: the hole's backing)
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_disabled, ambient_light_disabled;

#include "res://shaders/fog.gdshaderinc"

uniform float u_time = -1.0;
uniform float fog_k = 1.0;
uniform float fog_fly = 1.0;        // fog weight of a piece in flight
uniform vec3 tone_hi = vec3(0.157, 0.227, 0.275);   // #283a46
uniform vec3 tone_lo = vec3(0.212, 0.298, 0.341);   // #364c57
uniform vec3 crack_col = vec3(0.35, 0.40, 0.42);
uniform float crack_a = 1.0;
uniform float crack_rel = 0.0;      // 1: the crack is the glass's own colour times crack_mul
uniform float crack_mul = 1.5;
uniform float crack_w = 1.2;        // crack line width, px
uniform float crack_dim = 1.0;      // in-place colour once crazed
uniform vec3 crazed_col = vec3(0.3, 0.3, 0.3);
uniform float crazed_mix = 0.0;     // once crazed: toward crazed_col
uniform float dim_lo = 1.0;         // all glass in place, after the impact: dim at the foot ..
uniform float dim_hi = 1.0;         // .. and at the apex
uniform float dim_t = 0.12;         // over this many story s
uniform vec3 edge_col = vec3(0.06, 0.05, 0.04);
uniform float edge_w = 2.6;         // the hole's edge line, px
uniform vec3 rim_col = vec3(0.816, 0.557, 0.302);   // #d08e4d
uniform vec3 light_dir = vec3(0.0, 0.35, 0.94);    // toward the light (window space)
uniform float gravity = 9.8;
uniform float kill_y = -60.0;
uniform float floor_on = 1.0;
uniform float near_clip = 0.7;      // pieces nearer the camera than this are not drawn
uniform vec3 tube_a = vec3(0.0);    // a clear tube (window space) for a camera flying through
uniform vec3 tube_d = vec3(0.0, 0.0, -1.0);
uniform float tube_r = 0.0;         // 0: off
// the hall side only (glass.gd builds its two hall passes from this code, see "@HALL_ALPHA"):
// COLOR.a of a piece in place is its opacity there (the night behind the glass shows through);
// once crazed it is at least crazed_a; a piece in flight, a bar and every line are opaque
uniform float see_through = 0.0;
uniform float crazed_a = 0.0;

const float SAG = 0.025;

varying vec3 v_world;
varying vec3 v_col;
varying float v_fogw;
varying float v_rad;
varying float v_flag;
varying float v_tcrack;
varying float v_rel;
varying float v_rim;
varying float v_edge;
varying float v_alpha;

mat3 rot(vec3 a, float ang) {
	vec3 n = normalize(a + vec3(1e-6));
	float c = cos(ang);
	float s = sin(ang);
	float k = 1.0 - c;
	return mat3(
		vec3(c + n.x * n.x * k, n.y * n.x * k + n.z * s, n.z * n.x * k - n.y * s),
		vec3(n.x * n.y * k - n.z * s, c + n.y * n.y * k, n.z * n.y * k + n.x * s),
		vec3(n.x * n.z * k + n.y * s, n.y * n.z * k - n.x * s, c + n.z * n.z * k));
}

// the terrace (and the reveal floor in the arch) at window y 0, in front of the glass
bool on_floor(vec2 xz) {
	if (floor_on < 0.5 || xz.y > 0.0 || xz.y < -15.9) return false;
	if (xz.y > -7.94) return abs(xz.x) < 8.0;
	return xz.x * xz.x + (xz.y + 7.94) * (xz.y + 7.94) < 64.0;
}

// push a point out of the camera's clear tube (pure: depends on the point only)
vec3 tube(vec3 c) {
	if (tube_r <= 0.0) return c;
	vec3 d = normalize(tube_d);
	vec3 w = c - tube_a;
	vec3 q = tube_a + d * dot(w, d);
	vec3 o = c - q;
	float l = length(o);
	if (l >= tube_r) return c;
	vec3 dir = l > 1e-4 ? o / l : normalize(cross(d, vec3(0.0, 1.0, 0.0)) + vec3(1e-4));
	return q + dir * tube_r;
}

void vertex() {
	vec3 piv = CUSTOM0.xyz;
	float trel = CUSTOM0.w;
	float mode = UV2.x;
	vec3 loc = VERTEX;
	vec3 en = NORMAL;
	float tau = u_time - trel;
	float rel = 0.0;
	float creak = CUSTOM3.y;
	// the creak: the piece sags before it lets go
	float sag = creak > 0.0 ? SAG * smoothstep(-creak, 0.0, tau) : 0.0;
	vec3 p;
	if (mode < 1.5 && tau > 0.0) {
		rel = 1.0;
		if (mode < 0.5) {
			vec3 v = CUSTOM1.xyz;
			float tt = tau;
			float h = max(piv.y - sag, 0.0);
			float tl = (v.y + sqrt(v.y * v.y + 2.0 * gravity * h)) / gravity;
			vec3 land = piv + v * tl;
			bool landed = tt > tl && on_floor(land.xz);
			if (landed) {
				tt = tl;
			}
			mat3 R = rot(CUSTOM2.xyz, CUSTOM1.w * tt);
			vec3 c = piv + vec3(0.0, -sag, 0.0) + v * tt + vec3(0.0, -0.5 * gravity * tt * tt, 0.0);
			c = tube(c);
			if (CUSTOM3.z > 0.5) {
				// a chip that crumbles to powder: gone within a few hundredths
				loc *= 1.0 - smoothstep(0.0, 0.03, tau);
			}
			if (landed) {
				// lying on the floor: the piece flattened onto it
				c.y = 0.03;
				loc = R * loc;
				loc.y *= 0.18;          // lying askew on the others: still a readable flat shape
				R = mat3(1.0);
			}
			p = c + R * loc;
			en = R * en;
			if (c.y < kill_y) {
				p = c;
			}
		} else {
			float ang = CUSTOM1.x * (1.0 - exp(-tau / max(CUSTOM1.y, 1e-3)));
			mat3 R = rot(CUSTOM2.xyz, ang);
			p = piv + R * loc;
			en = R * en;
		}
	} else {
		// in place: edges pushed out 3 mm so neighbouring pieces overlap and leave no seam
		vec2 o = loc.xy;
		float l = length(o);
		if (mode < 0.5 && l > 1e-5) {
			o += o / l * 0.003 * UV.x;
		}
		p = piv + vec3(o, loc.z) + vec3(0.0, -sag, 0.0);
	}
	vec3 inplace = srgb2lin(COLOR.rgb);
	float a_in = see_through > 0.5 ? COLOR.a : 1.0;
	if (CUSTOM3.w > -0.5) {
		float dimk = mix(dim_lo, dim_hi, clamp(piv.y / 11.0, 0.0, 1.0));
		inplace *= mix(1.0, dimk, smoothstep(0.0, dim_t, u_time));
		float cz = smoothstep(CUSTOM3.w, CUSTOM3.w + 0.05, u_time);
		vec3 crazed = mix(inplace * crack_dim, srgb2lin(crazed_col), crazed_mix);
		inplace = mix(inplace, crazed, cz);
		a_in = mix(a_in, max(a_in, crazed_a), cz);
	}
	float tone = CUSTOM2.w;
	vec3 flat_c = tone < -0.5 ? inplace : srgb2lin(mix(tone_lo, tone_hi, tone));
	float k = rel * smoothstep(0.0, 0.025, tau);
	v_col = mix(inplace, flat_c, k);
	v_alpha = mix(a_in, 1.0, smoothstep(0.0, 0.004, tau) * rel);
	v_fogw = mix(COLOR.a, fog_fly, k) * fog_k;
	v_rel = rel;
	v_rad = UV.x;
	v_flag = UV.y;
	v_tcrack = UV2.y;
	v_edge = (1.0 - rel) * step(CUSTOM3.x, u_time);
	// a rim only where the window's light can reach it: in front of the opening, or within about
	// a metre of it (nothing lights a chip over the dark stone)
	float lit = (1.0 - smoothstep(3.5, 4.5, abs(p.x))) * (1.0 - smoothstep(11.5, 12.5, p.y))
		* step(-0.5, p.y) * (1.0 - smoothstep(1.0, 2.5, abs(p.z)));
	v_rim = rel * lit * smoothstep(-0.05, 0.4, dot(normalize(en + vec3(1e-6)), normalize(light_dir)));
	VERTEX = p;
	v_world = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
}

void fragment() {
	if (distance(v_world, CAMERA_POSITION_WORLD) < near_clip) {
		discard;
	}
	vec3 col = v_col;
	float fw = fwidth(v_rad);
	float band = smoothstep(1.0 - (crack_w + 0.2) * fw, 1.0 - (crack_w - 0.6) * fw, v_rad);
	float eband = smoothstep(1.0 - (edge_w + 0.4) * fw, 1.0 - (edge_w - 0.6) * fw, v_rad);
	float rband = smoothstep(1.0 - 2.0 * fw, 1.0 - 0.8 * fw, v_rad);
	float big = 1.0 - smoothstep(0.12, 0.3, fw);
	float crack = band * v_flag * step(v_tcrack, u_time) * (1.0 - v_rel) * big;
	vec3 cc = mix(srgb2lin(crack_col), v_col * crack_mul, crack_rel);
	col = mix(col, cc, crack * crack_a);
	float a_out = mix(v_alpha, 1.0, crack * crack_a);
	// the hole's hard, jagged edge: where the piece across this edge has gone
	float ek = eband * v_edge * step(0.5, v_flag) * (1.0 - smoothstep(0.2, 0.45, fw));
	col = mix(col, srgb2lin(edge_col), ek);
	a_out = mix(a_out, 1.0, ek);
	float rim = rband * v_rim * big;
	col = mix(col, srgb2lin(rim_col), rim);
	a_out = mix(a_out, 1.0, rim);
	// @HALL_ALPHA
	EMISSION = col;
	ALBEDO = vec3(0.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	FOG = deco_fog(v_world, CAMERA_POSITION_WORLD, v_fogw);
}
