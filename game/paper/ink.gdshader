shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 tint : source_color = vec3(1.0);
uniform float flash = 0.0;
uniform float glow = 0.0;
uniform sampler2D stock : repeat_enable, filter_linear_mipmap;
varying vec2 grain_uv;
varying vec3 sun;
void vertex() {
	grain_uv = (VERTEX.xy + VERTEX.z*vec2(.53,.7))/126.;
	sun = mat3(VIEW_MATRIX) * normalize(vec3(-.66,1.,.48));
}
void fragment() {
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW)<0.) n=-n;
	float light = dot(n,sun);
	float grain = texture(stock,grain_uv).r-.5;
	vec3 pigment = COLOR.rgb*tint;
	vec3 diffuse = mix(vec3(.65,.70,.79), vec3(1.04,1.00,.94),smoothstep(-.23,.48,light));
	diffuse += vec3(.085,.065,.035)*smoothstep(.58,.79,light);
	vec3 card = pigment*diffuse*(1.+.28*grain)+vec3(.027,.016,.008);
	float edge = 1.-smoothstep(.035,.19,dot(n,VIEW));
	card = mix(card,vec3(.11,.105,.095),edge*.54);
	ALBEDO = mix(card,pigment*1.07+.047,glow) + vec3(.65,.46,.28)*flash;
}
