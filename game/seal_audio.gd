extends RefCounted

# [attack frequency, release frequency, duration, transient, harmonic ratio].
const VOICES := {
	"cut":[395,95,.145,"air",1.32], "string":[590,170,.125,"pluck",1.57],
	"wisp":[380,790,.19,"fold",1.5], "bash":[195,61,.16,"thud",1.54],
	"contact":[228,68,.095,"snap",2.21],
	"金":[690,290,.19,"ring",2.76], "木":[245,145,.17,"pluck",1.48], "水":[290,540,.27,"ripple",1.51],
	"火":[320,100,.18,"crackle",1.65], "土":[155,48,.24,"thud",1.40], "风":[620,240,.24,"air",1.22],
	"雷":[480,123,.16,"snap",2.51], "明":[630,930,.32,"bell",2.01], "暗":[230,78,.28,"hollow",1.32],
	"血":[140,72,.27,"pulse",1.51], "空间":[310,790,.25,"fold",1.19], "时间":[790,390,.26,"tick",2.18],
	"loot":[510,880,.23,"bell",1.5], "hurt":[164,55,.15,"thud",1.47], "block":[530,245,.12,"ring",2.43],
	"alarm_lance":[185,330,.23,"pluck",1.48], "alarm_siphon":[330,510,.35,"hollow",1.41],
	"alarm_slam":[98,57,.36,"pulse",1.52], "alarm_shot":[490,680,.18,"tick",1.61],
	"alarm_mend":[420,590,.27,"ripple",2.02], "alarm_briar":[260,146,.30,"tick",1.53],
	"alarm_ring":[190,355,.46,"hollow",1.84], "lord_impact":[124,46,.32,"thud",1.26],
	"alarm_ember":[265,520,.30,"ripple",1.69], "ember_impact":[180,73,.18,"thud",1.46],
	"alarm_weave":[612,386,.28,"pluck",2.48], "alarm_glean":[414,740,.24,"bell",2.33],
	"coil_trip":[840,155,.16,"snap",2.59], "cinder_trip":[192,48,.22,"crackle",1.41],
	"alarm_disc":[290,660,.27,"ring",2.55], "bud_pick":[480,720,.17,"pluck",1.52],
	"wick":[830,690,.16,"bell",2.03], "alarm_breach":[238,430,.25,"ring",2.41],
	"wedge_hit":[200,64,.16,"thud",2.27], "quarry_chip":[720,1120,.21,"ring",2.81],
	"folio":[410,610,.20,"air",1.4], "siphon_tick":[590,260,.13,"hollow",1.52],
	"guard_clang":[880,465,.14,"ring",3.11]
}
const RATE := 22050

static func voice(key: String) -> AudioStreamWAV:
	var v: Array = VOICES[key]
	var frames := roundi(float(v[2])*RATE)
	var pcm := PackedByteArray()
	pcm.resize(frames*2)
	var phase := 0.0
	var noise := RandomNumberGenerator.new()
	noise.seed = key.hash()
	var smooth := 0.0
	for i in frames:
		var u := float(i)/frames
		var t := float(i)/RATE
		var frequency := lerpf(v[0],v[1],u)
		var gain := minf(1.0,t/0.006)*pow(1-u,1.6)
		var breath := noise.randf_range(-1,1)
		smooth = lerpf(smooth,breath,0.16)
		var transient := 0.0
		match v[3]:
			"air":
				transient = smooth*1.8
				gain *= sin(PI*u)
			"crackle": transient = breath*0.40*exp(-11*u)
			"ring","bell": transient = sin(phase*3.83)*exp(-8*u)*0.18
			"thud","pluck": transient = smooth*0.56*exp(-30*u)
			"snap":
				frequency *= 1+0.22*sin(59*u)
				transient = breath*0.34*exp(-5*u)
			"ripple": frequency *= 1+0.13*sin(u*TAU*3)
			"hollow": gain *= .7+.3*cos(u*TAU*2)
			"pulse": gain *= .4+.6*pow(cos(PI*u*2),2)
			"fold": frequency *= 1.0 if u < .46 else 0.51
			"tick": gain *= .30+.70*exp(-16*fmod(u,0.42))
		phase += TAU*frequency/RATE
		var tone := sin(phase)*(.22 if v[3]=="air" else .70)+sin(phase*float(v[4]))*.24
		pcm.encode_s16(i*2,roundi(clampf((tone+transient)*gain,-1,1)*13200))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = pcm
	return clip

static func cast_clip(tags: Array, voices: Dictionary) -> AudioStreamWAV:
	var main: AudioStreamWAV = voices[tags[0]]
	if tags.size() == 1:
		return main
	var accent: AudioStreamWAV = voices[tags[1]]
	var lead := main.data
	var tail := accent.data
	var delay := roundi(0.055*RATE)*2
	var data := PackedByteArray()
	data.resize(maxi(lead.size(),delay+tail.size()))
	for i in range(0,data.size(),2):
		var a := lead.decode_s16(i) if i < lead.size() else 0
		var b := tail.decode_s16(i-delay) if i >= delay and i-delay < tail.size() else 0
		data.encode_s16(i,roundi(.77*a+.36*b))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = data
	return sound
