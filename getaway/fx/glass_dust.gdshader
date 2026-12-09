// The veil of fine glass dust (getaway/fx/glass.gd): a few soft flat camera-facing discs that
// spread from the hole and thin out. Closed form in u_time (story s since impact).
// VERTEX.xy: unit disc offset; COLOR.a: 1 at the centre, 0 at the rim; CUSTOM0: start centre
// (window space) xyz, w: birth time; CUSTOM1: velocity xyz, w: spread speed (m/s); UV2: x peak
// alpha, y life (s).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform;

#include "res://shaders/fog.gdshaderinc"

uniform float u_time = -1.0;
uniform vec3 dust_col = vec3(0.435, 0.545, 0.576);   // #6f8b93
uniform float fog_k = 1.0;
uniform float gravity = 2.0;   // dust barely sinks

varying float v_a;
varying vec3 v_world;

void vertex() {
	float tau = u_time - CUSTOM0.w;
	float life = max(UV2.y, 0.01);
	float a = 0.0;
	vec3 c = CUSTOM0.xyz;
	float r = 0.0;
	if (tau > 0.0) {
		c += CUSTOM1.xyz * tau / (1.0 + 1.5 * tau) + vec3(0.0, -0.5 * gravity * tau * tau, 0.0);
		r = 0.15 + CUSTOM1.w * tau / (1.0 + 2.0 * tau);
		a = UV2.x * smoothstep(0.0, 0.03, tau) * exp(-tau / life);
	}
	vec4 cv = MODELVIEW_MATRIX * vec4(c, 1.0);
	// no soft blob over the lens: a veil near the camera thins out
	a *= smoothstep(2.0, 6.0, -cv.z);
	VERTEX = cv.xyz + vec3(VERTEX.xy * r, 0.0);
	v_world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_a = a * COLOR.a;
}

void fragment() {
	ALBEDO = srgb2lin(dust_col);
	ALPHA = clamp(v_a, 0.0, 1.0);
	FOG = deco_fog(v_world, CAMERA_POSITION_WORLD, fog_k);
}
