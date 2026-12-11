// THE GARDENS: flat painted plants drawn by the thousand (gardens/flora.gd, one MultiMesh per kind).
// Same look as shaders/deco_surface.gdshader (flat sRGB colour as EMISSION, the shared haze), but
//   - both sides of every blade are drawn (cull_disabled), so a frond never vanishes from behind;
//   - every vertex carries TWO colours: COLOR.rgb the plant in shadow, CUSTOM0.rgb the same part
//     lit by a lamp at the plant's foot; COLOR.a is how much that vertex takes the lamp
//     (undersides and low fronds 1, the top of the crown 0);
//   - every instance carries INSTANCE_CUSTOM = (lamp 0..1, brightness 0.5..1.5, hue -1..1, fog weight);
//     the instance colour (MultiMesh use_colors) is NOT used, so nothing here depends on it;
//   - tone: the open world's darkening of dark surfaces (openworld/lots/buildings/building.gd
//     _tone, TONE 0.7), per pixel, because the installer tones only `surfaces`. Plants are not light
//     sources, so unlike the building rule a warm plant colour (a maroon flower, a lit trunk foot) is
//     toned like any other dark colour, and the lamp-lit colour is toned a little (lit_tone);
//   - near-camera shrink: when the camera comes within near_out of an instance's leafy part, the
//     whole instance scales toward its root and is gone at near_in (no dither), so the follow camera
//     never looks through a leaf. The leafy part is a capsule along the instance's own up axis from
//     leaf_lo to leaf_hi (fractions of its height) with a radius of leaf_r times its width; flora.gd
//     sets these per kind (low plants vanish over a short band, so no half-shrunk plant shows).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_disabled, ambient_light_disabled, shadows_disabled;

#include "res://shaders/fog.gdshaderinc"

uniform float tone = 1.0;          // 1 = stand-alone scene; 0.7 = installed in the open world
uniform float lit_tone = 0.4;      // the lamp-lit colour is toned by mix(tone, 1, lit_tone)
uniform float lamp_gain = 1.0;     // scales every instance's lamp amount
uniform vec3 hue_warm = vec3(1.00, 1.06, 0.86);  // hue +1: a little more yellow-green (never olive)
uniform vec3 hue_cool = vec3(0.88, 1.00, 1.08);  // hue -1: a little more blue-green
uniform float leaf_lo = 0.0;       // the leafy part starts at this fraction of the height
uniform float leaf_hi = 1.0;       // ... and ends here (vines hang: -1 .. 0)
uniform float leaf_r = 0.5;        // its radius as a fraction of the instance's width
uniform float near_in = 0.35;      // m from the leafy part: shrunk to the root
uniform float near_out = 3.0;      // m: full size
// Per-instance distance gate (m, camera to the instance's root): the instance is drawn only when
// gate_lo <= d < gate_hi (gate_hi 0 = no upper end). flora.gd sets it per node: the fine near
// shapes (0 .. 45 m), the plain shapes (45 m .. the caller's range), the far kinds (340 .. 900 m).
// A node's visibility range is measured to the centre of its whole box, so on a long ledge it
// cannot switch plant by plant; this gate does, and the node ranges only cull whole nodes.
// Each edge moves per instance by up to +-gate_soft_lo / +-gate_soft_hi, by a hash of the
// instance's root, so a level changes plant by plant over a band of distance and never in one
// step. The fine and the plain node of one plant share its root and so its hash: they switch at
// exactly the same distance (no double, no hole).
uniform float gate_lo = 0.0;
uniform float gate_hi = 0.0;
uniform float gate_soft_lo = 0.0;
uniform float gate_soft_hi = 0.0;
// The far kinds keep a readable size: from gate_lo to gate_hi the height grows by far_grow and each
// strand of a far vine widens about its own centre (UV.x) by far_widen.
uniform float far_grow = 0.0;
uniform float far_widen = 0.0;

varying vec3 v_world;
varying vec4 v_inst;
varying vec3 v_lit;

uint hash_u(uint x) {
	x ^= x >> 16u;
	x *= 2146121005u;
	x ^= x >> 15u;
	x *= 2221713035u;
	x ^= x >> 16u;
	return x;
}

// 0..1, the same for every node that draws an instance with this root
float root_hash(vec3 r) {
	uint h = hash_u(floatBitsToUint(r.x) ^ hash_u(floatBitsToUint(r.z) + 1013904223u) ^ hash_u(floatBitsToUint(r.y) + 374761393u));
	return float(h >> 8u) * (1.0 / 16777216.0);
}

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 up = MODEL_MATRIX[1].xyz;
	vec3 a = root + up * leaf_lo;
	vec3 ab = up * (leaf_hi - leaf_lo);
	vec3 cam = CAMERA_POSITION_WORLD;
	float t = clamp(dot(cam - a, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
	float rad = length(MODEL_MATRIX[0].xyz) * leaf_r;
	float d = max(length(cam - (a + ab * t)) - rad, 0.0);
	float dr = length(cam - root);
	float j = root_hash(root) * 2.0 - 1.0;
	float lo = gate_lo + j * gate_soft_lo;
	float hi = gate_hi + j * gate_soft_hi;
	float gate = step(lo, dr) * (gate_hi > 0.0 ? step(dr, hi) : 1.0);
	if (far_grow > 0.0 || far_widen > 0.0) {
		float f = smoothstep(gate_lo, gate_hi > gate_lo ? gate_hi : gate_lo + 500.0, dr);
		VERTEX.x = UV.x + (VERTEX.x - UV.x) * (1.0 + far_widen * f);
		VERTEX.y *= 1.0 + far_grow * f;
	}
	VERTEX *= smoothstep(near_in, near_out, d) * gate;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_inst = INSTANCE_CUSTOM;
	v_lit = CUSTOM0.rgb;
}

// the tone rule for a plant: dark colours darken by `tone`, lighter ones less (no warm exemption)
vec3 plant_tone(vec3 l) {
	float luma = dot(l, vec3(0.2126, 0.7152, 0.0722));
	return l * mix(tone, 1.0, smoothstep(0.06, 0.2, luma));
}

void fragment() {
	float k = clamp(COLOR.a * v_inst.x * lamp_gain, 0.0, 1.0);
	vec3 hue = v_inst.z >= 0.0 ? mix(vec3(1.0), hue_warm, v_inst.z) : mix(vec3(1.0), hue_cool, -v_inst.z);
	vec3 dark = plant_tone(srgb2lin(COLOR.rgb) * hue * v_inst.y);
	vec3 lit = srgb2lin(v_lit) * mix(vec3(1.0), hue, 0.5) * mix(tone, 1.0, lit_tone);
	EMISSION = mix(dark, lit, k);
	ALBEDO = vec3(0.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	FOG = deco_fog(v_world, CAMERA_POSITION_WORLD, v_inst.w);
}

void light() {
}
