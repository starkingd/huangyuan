shader_type canvas_item;
render_mode unshaded;
uniform sampler2D sky : source_color, filter_linear, repeat_enable;
uniform sampler2D terrain : source_color, filter_nearest;
uniform sampler2D field : source_color, filter_nearest;
uniform sampler2D gravel : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 origin;
uniform vec2 forward;
uniform vec2 camera;
uniform vec2 flat_scale;
uniform vec2 map_size;
uniform vec2 corner;
uniform vec2 extent;
uniform float horizon;
uniform float altitude;
uniform float focal;
uniform float yaw;
uniform vec3 haze : source_color;

void fragment(){
	vec2 pixel = corner + UV * extent;
	vec2 uv = vec2(0.657 + yaw / TAU + atan((pixel.x - 240.0) / focal) * .324,
		clamp(0.78 + (pixel.y - horizon) / 221.0, 0.002, 0.997));
	vec3 col = texture(sky, uv).rgb;
	float seam = smoothstep(.92,1.,fract(uv.x));
	col = mix(col,texture(sky, vec2(1.0-fract(uv.x),uv.y)).rgb,seam);
	float sun = length((uv-vec2(.724,.414))*vec2(3.,1.));
	col += vec3(.12,.085,.04)*exp(-sun*6.)*(.93+.07*sin(TIME*.74));
	if(pixel.y > horizon){
		float depth = altitude * focal / (pixel.y - horizon);
		vec2 right = vec2(-forward.y, forward.x);
		vec2 p = origin + depth * (forward + right * ((pixel.x - 240.0) / focal));
		vec2 local = (p * flat_scale - camera) / vec2(480.0,270.0);
		vec3 ground = texture(terrain, p / map_size).rgb;
		if (all(greaterThanEqual(local,vec2(0.0))) && all(lessThan(local,vec2(1.0)))) {
			ground = texture(field,local).rgb;
		}
		vec3 stone = texture(gravel, p/93.0, .55).rgb;
		float overlay = smoothstep(.42,.65,max(max(ground.r,ground.g),ground.b));
		vec3 surface = floor((stone*0.77+ground*0.23)*14.)/14.;
		float rays = sin(p.x*.02+p.y*.047+sin(p.y*.02+TIME*.2))*.5+.5;
		vec3 lit = mix(vec3(.81,.82,.92),vec3(1.25,1.05,.84),smoothstep(.28,.48,rays));
		ground = mix((surface*.66+ground*.44)*lit,ground,overlay);
		float edge = min(min(p.x,p.y),min(map_size.x-p.x,map_size.y-p.y));
		ground = mix(ground, haze, smoothstep(53.0,330.0,depth)*0.88);
		ground *= 0.84 + 0.16*smoothstep(20.0,110.0,depth);
		col = mix(col,ground,smoothstep(0.0,10.0,edge)*(1.0-smoothstep(410.0,660.0,depth)));
	}
	COLOR = vec4(col,1.0);
}
