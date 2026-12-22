shader_type canvas_item;
render_mode unshaded;
uniform sampler2D terrain : source_color, filter_linear;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 origin;
uniform vec2 extent;
uniform int region;
uniform float clock;
void fragment(){
	vec2 p=origin+UV*extent;
	vec2 m=p/vec2(textureSize(terrain,0));
	vec2 q=p*vec2(1.,1.39);
	vec3 rock=texture(stone,q/235.).rgb;
	vec3 grit=texture(stone,q/76.+vec2(.6,.4)).rgb;
	vec2 texel=1./vec2(textureSize(terrain,0));
	m+=texel*(vec2(rock.r,grit.g)-.38)*5.;
	vec3 base=vec3(0.);
	for(int i=-1;i<=1;i++){
		for(int j=-1;j<=1;j++){
			base+=texture(terrain,m+vec2(float(i),float(j))*texel*2.).rgb/9.;
		}
	}
	float noise=rock.r*.72+grit.g*.28;
	float road=smoothstep(.20,.35,base.r+noise*.12-.048);
	vec3 meadow=vec3(.09,.235,.218);
	vec3 trail=vec3(.46,.367,.248);
	vec3 amber=vec3(.50,.39,.14);
	if(region==1){
		road=smoothstep(.50,.64,base.r+noise*.1);
		meadow=vec3(.39,.205,.173);
		trail=vec3(.74,.48,.26);
		amber=vec3(.74,.31,.11);
	}
	if(region==2){
		road=smoothstep(.34,.45,base.r+noise*.11);
		meadow=vec3(.14,.32,.40);
		trail=vec3(.53,.64,.71);
		amber=vec3(.23,.52,.68);
	}
	vec3 albedo=mix(meadow,trail,road);
	vec3 surface=albedo*(.42+noise*1.42)+base*.19+vec3(.14,.18,.17)*(rock.g-rock.r);
	float cloud=sin(q.x*.021+q.y*.012+sin(q.y*.034+clock*.11)*.65+clock*.18)
		+.51*cos(q.y*.033-q.x*.012-clock*.19)+.28*cos(q.x*.071+q.y*.032);
	float sun=smoothstep(-.62,.84,cloud+noise*.37);
	surface*=mix(vec3(.73,.84,.98),vec3(1.18,1.12,.98),sun);
	surface+=amber*(.10+.15*(1.-road))*sun*smoothstep(.28,.6,noise);
	float rim=length((UV-.5)*vec2(1.05,1.2));
	COLOR=vec4(surface*(1.-.27*smoothstep(.32,.79,rim)),1.);
}
