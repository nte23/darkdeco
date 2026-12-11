// THE GARDENS: small lantern halos by the thousand (gardens/flora.gd halo_rows() / nodes(), one MultiMesh).
// One quad per halo, turned toward the camera in the vertex shader, so it reads as the same round
// soft halo from every side (the builder's glow is a disc facing +z only). Additive, like
// shaders/deco_glow.gdshader: radial falloff, cut by the shared haze with a fog attenuation.
// Where the halo meets a surface (a wall behind a lamp, the floor under an uplight) it fades out
// softly over `soft` metres instead of showing a hard straight cut; flora.gd also lifts every halo
// centre at least one radius above the floor it is given, so the ground never cuts it.
//   mesh: a unit quad, VERTEX.xy in -1..1, UV 0..1
//   instance transform: origin = halo centre, basis length = radius in metres
//   INSTANCE_CUSTOM = (r, g, b sRGB colour, intensity)
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://shaders/fog.gdshaderinc"

uniform float falloff = 2.2;     // radial exponent (deco_glow uses 2.0 .. 2.2)
uniform float fog_att = 0.6;     // how much the haze eats the halo (kit.gd halo uses 0.6)
uniform float gain = 1.0;
uniform float soft = 0.6;        // m: fade where the quad comes this close to the scene behind it
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

varying vec3 v_world;
varying vec4 v_col;
varying float v_depth;

void vertex() {
	float r = length(MODEL_MATRIX[0].xyz);
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec4 vc = VIEW_MATRIX * vec4(centre, 1.0);
	vec3 vp = vc.xyz + vec3(VERTEX.xy * r, 0.0);
	v_world = (INV_VIEW_MATRIX * vec4(vp, 1.0)).xyz;
	v_col = INSTANCE_CUSTOM;
	v_depth = -vp.z;
	POSITION = PROJECTION_MATRIX * vec4(vp, 1.0);
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float shape = pow(max(1.0 - d, 0.0), falloff);
	float zs = texture(depth_tex, SCREEN_UV).r;
	vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, zs, 1.0);
	float scene_d = -sv.z / sv.w;
	float touch = clamp((scene_d - v_depth) / max(soft, 1e-3), 0.0, 1.0);
	vec4 fg = deco_fog(v_world, CAMERA_POSITION_WORLD, 1.0);
	ALBEDO = srgb2lin(v_col.rgb) * v_col.a * gain * shape * touch * (1.0 - fg.a * fog_att);
}
