// The hot flare at the point of impact (getaway/fx/glass.gd): camera-facing discs, additive.
// VERTEX.xy: offset in the disc (m, view plane); COLOR: sRGB colour, a: strength at that vertex;
// CUSTOM0: centre (window space) xyz, w: falloff exponent. `amount` is set per frame (0..1).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, skip_vertex_transform;

uniform float amount = 0.0;
uniform float toward = 0.35;   // pulled toward the camera (m)
uniform float scale = 1.0;

varying vec4 v_c;
varying float v_fall;

vec3 srgb2lin_f(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	vec4 cv = MODELVIEW_MATRIX * vec4(CUSTOM0.xyz, 1.0);
	vec3 dir = normalize(cv.xyz);
	VERTEX = cv.xyz - dir * toward + vec3(VERTEX.xy * scale, 0.0);
	v_c = COLOR;
	v_fall = CUSTOM0.w;
}

void fragment() {
	float r = clamp(length(UV * 2.0 - 1.0), 0.0, 1.0);
	float shape = pow(1.0 - r, max(v_fall, 0.01));
	ALBEDO = srgb2lin_f(v_c.rgb) * shape * v_c.a * amount;
}
