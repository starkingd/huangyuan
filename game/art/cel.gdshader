shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 tint : source_color = vec3(1.);
uniform float flash=0.0;
uniform float glow=0.0;
varying vec3 sun_dir;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
varying vec2 grain_uv;
void vertex(){
	// Bind wear to local geometry, including articulated and rotating parts.
	grain_uv = (VERTEX.xy + VERTEX.z*vec2(.56,.71))*.025;
	sun_dir = (VIEW_MATRIX*vec4(normalize(vec3(-.55,.82,.38)),0.)).xyz;
}
void fragment(){
	vec3 n = normalize(NORMAL);
	float f = dot(n,sun_dir);
	vec3 light = mix(vec3(.70,.73,.88), vec3(1.05,1.02,.99), smoothstep(-.05,.01,f));
	light += vec3(.27,.21,.11)*smoothstep(.5,.56,f);
	vec3 albedo = pow(COLOR.rgb,vec3(.79))*tint;
	float rim = 1.-smoothstep(.10,.26,abs(dot(n,VIEW)));
	float grain=texture(patina,grain_uv).r;
	vec3 c = albedo*light*(.77+.65*grain) + rim*vec3(.35,.26,.12)*max(f,0.);
	c *= mix(.48,1.,smoothstep(.02,.12,abs(dot(n,VIEW))));
	c += vec3(.5,.37,.17)*smoothstep(.79,.92,dot(reflect(-sun_dir,n),VIEW))*smoothstep(.23,.64,albedo.r);
	c += vec3(.1,.065,.02)*smoothstep(.35,.7,albedo.r);
	c = mix(c,albedo,glow);
	c += vec3(.54,.32,.12)*flash;
	ALBEDO = c;
}
