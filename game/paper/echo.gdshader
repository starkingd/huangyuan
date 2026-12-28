shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
varying vec4 wash;
void vertex() {
	wash = INSTANCE_CUSTOM;
}
void fragment() {
	float edge = 1. - smoothstep(.06,.55,abs(dot(normalize(NORMAL),VIEW)));
	float print = dot(COLOR.rgb,vec3(.25,.62,.13));
	ALBEDO = wash.rgb * (.39 + print * .77 + edge * .43);
	ALPHA = wash.a * (.6 + .4 * max(edge,print));
}
