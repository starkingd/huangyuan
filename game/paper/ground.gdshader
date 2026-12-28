shader_type canvas_item;
render_mode unshaded;
uniform sampler2D terrain : filter_linear, repeat_disable;
uniform sampler2D stock : filter_linear_mipmap, repeat_enable;
uniform sampler2D silhouettes : filter_linear, repeat_disable;
uniform bool directional = true;
uniform vec2 shadow_x;
uniform vec2 shadow_y;
uniform vec2 origin;
uniform vec2 extent;
uniform int region;
uniform float clock;

float cast_shadow(vec2 world) {
	vec2 uv = vec2(dot(world,shadow_x),dot(world,shadow_y))+.5;
	vec2 step_uv = 1.25/vec2(textureSize(silhouettes,0));
	float a = texture(silhouettes,uv).a*2.;
	a += texture(silhouettes,uv+step_uv).a+texture(silhouettes,uv-step_uv).a;
	step_uv.x = -step_uv.x;
	a += texture(silhouettes,uv+step_uv).a+texture(silhouettes,uv-step_uv).a;
	return a/6.;
}

void fragment() {
	vec2 p = origin+UV*extent;
	vec2 q = p*vec2(1.,1./.72);
	vec2 relief = texture(terrain,(p+2.)/(vec2(textureSize(terrain,0))*4.)).rg;
	float fibre = texture(stock,q/135.).r-.5;
	float fleck = texture(stock,q*vec2(1.,1.95)/88.).r-.5;
	float wash = texture(stock,q/650.).r-.5;
	float shade = .5+.28*sin(q.x*.028+sin(q.y*.044))+.16*cos(q.y*.036-q.x*.029)+.17*(relief.g-.5)+.033*wash;
	vec3 base = vec3(.205,.45,.417);
	vec3 high = vec3(.605,.702,.414);
	vec3 sand = vec3(.829,.67,.45);
	vec3 pen = vec3(.20,.22,.132);
	vec3 cream = vec3(1.,.879,.58);
	if(region==1){
		base=vec3(.61,.285,.217);
		high=vec3(.992,.633,.303);
		sand=vec3(.976,.786,.518);
		pen=vec3(.419,.202,.196);
		cream=vec3(1.,.915,.59);
	}
	if(region==2){
		base=vec3(.231,.445,.57);
		high=vec3(.763,.891,.923);
		sand=vec3(.79,.89,.91);
		pen=vec3(.165,.332,.432);
		cream=vec3(.97,1.,1.);
	}
	// Three overlapping areas of printed colour. Narrow lips stay on the sunlit side.
	vec3 meadow=mix(base,high,.31+.15*smoothstep(.38,.40,shade)+.075*smoothstep(.675,.70,shade)+.10*shade);
	meadow*=.89+.12*shade+.12*wash;
	float d=(relief.r-.5)*56.+.99*fibre+.53*fleck;
	float lip=smoothstep(-.9,.05,d)*(1.-smoothstep(.18,1.05,d));
	float rim=smoothstep(-.55,.15,d)*(1.-smoothstep(.48,3.05,d));
	vec3 trail=sand*(.985+.17*wash-.16*smoothstep(-5.,-.8,d));
	vec3 sheet=mix(trail,meadow,smoothstep(-.9,.05,d));
	sheet=mix(sheet,pen,.54*rim);
	sheet=mix(sheet,cream,.86*lip);
	// Light moving over the page, not over the HUD. Pigment is stationary in world space.
	float cloud=sin(q.x*.016-q.y*.012+clock*.18)+.68*sin(q.y*.025+clock*.24+sin(q.x*.02));
	sheet*=mix(vec3(.78,.86,.96),vec3(1.095,1.046,.95),smoothstep(-1.36,1.42,cloud+.19*wash));
	sheet*=1.+.215*fibre+.126*fleck;
	float shadow = directional ? cast_shadow((UV-.5)*extent*vec2(1.,1./.72)) : 0.;
	sheet*=mix(vec3(1.),vec3(.56,.62,.69),shadow);
	float edge=length((UV-.5)*vec2(1.08,1.18));
	COLOR=vec4(sheet*(1.-.26*smoothstep(.33,.86,edge)),1.);
}
