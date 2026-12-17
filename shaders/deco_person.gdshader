// Flat "painted" surface for PEOPLE: deco_surface plus one painted key light.
// Every colour gets two flat tones, a lit one and a shadow one, split by a hard edge where
// the surface turns away from the key light (a cel terminator, antialiased, no gradient).
// Vertex data contract (scripts/actors/person_rig.gd):
//   COLOR.rgb   : sRGB base colour ("as seen" mid tone)      COLOR.a : fog weight
//   UV2.x       : lamp receptivity (real lights, as in deco_surface)
//   CUSTOM0.xyz : paint normal (smoothed across facets; zero = use the face normal)
//   CUSTOM0.w   : paint strength (0 = flat colour, 1 = full two-tone)
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled, ambient_light_disabled;

#include "res://shaders/fog.gdshaderinc"

uniform float lamp_wrap = 0.25;
uniform vec3 key_dir = vec3(0.55, 0.5, 0.65);    // world space, toward the light
uniform float key_edge = 0.05;                   // where the terminator sits (N.L)
uniform vec3 shadow_mul = vec3(0.60, 0.58, 0.60);
uniform vec3 lit_mul = vec3(1.06, 1.05, 1.03);
uniform vec3 lit_add = vec3(0.004, 0.004, 0.003);
// Only the trouser legs set this. Sine, cosine and distance from knee to ankle.
instance uniform vec3 hem_roll = vec3(0.0);
// Pelvis-local skirt displacement at the front, back and sides.
instance uniform vec3 skirt_swing = vec3(0.0);

varying vec3 v_world;
varying vec2 v_aux;
varying vec3 v_paint_n;
varying float v_paint_w;

void vertex() {
	vec3 pn = dot(CUSTOM0.xyz, CUSTOM0.xyz) > 0.01 ? CUSTOM0.xyz : NORMAL;
	if (hem_roll.z > 0.0) {
		vec2 cuff = VERTEX.yz + vec2(hem_roll.z, 0.0);
		float weight = 1.0 - smoothstep(0.015, 0.165, cuff.x);
		mat2 roll = mat2(hem_roll.yx, vec2(-hem_roll.x, hem_roll.y));
		VERTEX.yz += (roll * cuff - cuff) * weight;
		pn.yz = mix(pn.yz, roll * pn.yz, weight);
	}
	if (any(notEqual(skirt_swing, vec3(0.0)))) {
		float drape = smoothstep(0.0, 0.35, -VERTEX.y);
		float edge = clamp(VERTEX.z / 0.115, -1.0, 1.0);
		VERTEX.z += edge * (edge > 0.0 ? skirt_swing.x : skirt_swing.y) * drape;
		VERTEX.x += skirt_swing.z * drape;
	}
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_aux = UV2;
	v_paint_n = normalize((MODEL_MATRIX * vec4(pn, 0.0)).xyz);
	v_paint_w = CUSTOM0.w;
}

void fragment() {
	float ndl = dot(normalize(v_paint_n), normalize(key_dir)) - key_edge;
	float aa = max(fwidth(ndl) * 0.75, 1e-4);
	float lit = smoothstep(-aa, aa, ndl);
	vec3 c = COLOR.rgb;
	vec3 two = mix(c * shadow_mul, c * lit_mul + lit_add, lit);
	vec3 base = srgb2lin(clamp(mix(c, two, v_paint_w), 0.0, 1.0));
	EMISSION = base;
	ALBEDO = vec3(v_aux.x);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	FOG = deco_fog(v_world, CAMERA_POSITION_WORLD, COLOR.a);
}

void light() {
	float w = clamp((dot(NORMAL, LIGHT) + lamp_wrap) / (1.0 + lamp_wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += w * ATTENUATION * LIGHT_COLOR / PI;
}
