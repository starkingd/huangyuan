extends Node

const DEFAULT_URL := "https://wuxing-expedition-coop.starkingd.workers.dev"
var game
var endpoint := DEFAULT_URL
var box := Panel.new()
var user := LineEdit.new()
var login_key := LineEdit.new()
var room := LineEdit.new()
var status := Label.new()
var roster := Label.new()
var account_controls := []
var party_controls := []
var go: Button
var key_copy: Button
var logout: Button
var account := ""
var secret := ""
var sock: WebSocketPeer
var hello := {}
var room_id := ""
var host_name := ""
var active := false
var ending := false
var taking := false
var teammates := {}
var ally_passages:Array[Dictionary]=[]
var fold_supported:=false
var doors_supported:=false
var shatter_supported:=false
var charge_supported:=false
var fruit_supported:=false
var bud_wait:Dictionary={}
var dragon_hits:=[]
var field_pending:={}
var guise_supported:=false
var needle_supported:=false
var seat_supported:=false
var passage_supported:=false
var curtain_supported:=false
var spring_supported:=false
var channel_supported:=false
var contract_supported:=false
var forge_supported:=false
var vigil_supported:=false
var earth_supported:=false
var forest_supported:=false
var last_hurt_ticket:=-1
var room_channels:Array[Dictionary]=[]
var room_springs:Array[Dictionary]=[]
var water_receipt:=0
var water_used:=0.0
var water_ack_pending:=false
var room_curtains:Array=[]
var field_serial:=0

func seat_request(slot:int,item:Dictionary,p:Vector2,rows:Array,paid:float) -> void:
	field_request(slot,item,paid,{"t":"seats","p":[p.x,p.y],"seen":rows.map(func(row):return row.unit.id)})

func field_request(slot:int,item:Dictionary,paid:float,msg:Dictionary) -> void:
	field_serial+=1
	field_pending[item.uid]={"slot":slot,"paid":paid,"serial":field_serial,"debt":game.borrowed_time.get(item.uid,0.0) if paid>0 else 0.0}
	send(msg.merged({"slot":slot,"uid":item.uid,"seq":field_serial}))
var ally_forms:={}
func door_request(op:String,slot:int,item:Dictionary,plan:Dictionary,paid:int) -> void:
	var p:Vector2=plan.get("src",plan.gap)
	field_pending[item.uid]={"slot":slot,"paid":paid}
	send({"t":"shutter","op":op,"slot":slot,"uid":item.uid,"p":[p.x,p.y],"gap":[plan.gap.x,plan.gap.y],"axis":[plan.axis.x,plan.axis.y]})
var fold_wait:=0.0
func fold_move(op:String,slot:int,item:Dictionary,pos:Vector2) -> void:
	if op=="mark":send({"t":"move","p":[pos.x,pos.y]})
	if op=="back":fold_wait=2.0
	send({"t":"fold","op":op,"slot":slot,"uid":item.uid,"p":[pos.x,pos.y]})
var ally_pose := {}
var blade_hits:=[]
func blade_hit(id:int,amount:float) -> void:
	blade_hits.append([id,amount])
	if blade_hits.size()>=48:
		send({"t":"blade_hits","hits":blade_hits})
		blade_hits.clear()
var foes := {}
var warnings := {}
var foreign_veils:Array=[]
var veil_serial:=0
var shade_headings:Dictionary={}
var flashes := []
var http := HTTPRequest.new()
var operation := ""
var push_left := 0.0
var inbox_left := 0.0
var joined := false
var login_file := ConfigFile.new()

func _ready() -> void:
	var override := OS.get_environment("ELEMENTAL_COOP_URL")
	if not override.is_empty():
		endpoint = override.trim_suffix("/")
	elif OS.has_feature("web"):
		endpoint=str(JavaScriptBridge.eval("location.origin"))+"/coop"
	http.timeout = 12
	add_child(http)
	http.request_completed.connect(response)
	add_child(box)
	box.z_index = 12
	box.size = Vector2(480,270)
	box.add_theme_font_override("font",game.hud.type)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#142623")
	box.add_theme_stylebox_override("panel",style)
	box.hide()
	var title := Label.new()
	title.text = "联机远征"
	place(title,22,10,150,23,16)
	button("返回",385,10,73,leave_panel)
	user.placeholder_text = "用户名"
	user.max_length = 16
	login_key.placeholder_text = "已有账号：粘贴登录密钥"
	login_key.max_length = 64
	login_key.secret = true
	place(user,22,46,135,24)
	place(login_key,165,46,293,24)
	account_controls = [user,login_key,button("注册新账号",22,77,99,func(): auth("register")),button("登录",128,77,81,func(): auth("login"))]
	room.placeholder_text = "输入 8 位房间号"
	room.max_length = 8
	place(room,22,117,140,25)
	party_controls = [room,button("加入房间",168,117,86,func(): connect_room(false)),button("创建房间",262,117,90,func(): connect_room(true))]
	key_copy = button("复制登录密钥",307,49,151,func(): copy_text(secret,"已复制登录密钥，请私下保存"))
	logout = button("切换账号",22,49,98,sign_out)
	place(roster,22,85,435,67)
	roster.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	go = button("全队出发",317,161,141,func(): send({"t":"start"}))
	party_controls.append(button("复制房间号",22,161,120,func(): copy_text(room_id,"已复制房间号")))
	place(status,22,204,436,49)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if OS.has_feature("huangyuan_3d") or OS.has_feature("bili_toy"):
		set_process(false)
		return
	var path: String = game.profile_path+".coop"
	if get_tree().has_meta("client_account"):
		var session:Dictionary=get_tree().get_meta("client_account")
		account=session.name
		secret=session.key
		endpoint=preload("res://client_login.gd").LOGIN
	elif login_file.load(path)==OK:
		account = login_file.get_value("account","name","")
		secret = login_file.get_value("account","key","")
	inbox_left = 3
	refresh()

func place(c: Control,x:int,y:int,w:int,h:int,px:=11) -> void:
	box.add_child(c)
	c.position=Vector2(x,y)
	c.size=Vector2(w,h)
	c.add_theme_font_override("font",game.hud.type)
	c.add_theme_font_size_override("font_size",px)

func button(title:String,x:int,y:int,w:int,cb:Callable) -> Button:
	var b := Button.new()
	b.text=title
	place(b,x,y,w,24)
	b.pressed.connect(cb)
	return b

func copy_text(value:String,msg:String) -> void:
	if not value.is_empty():
		DisplayServer.clipboard_set(value)
		status.text = msg

func open() -> void:
	if OS.has_feature("huangyuan_3d") or OS.has_feature("bili_toy"):return
	game.logistics.search.hide()
	box.show()
	if account.is_empty():
		status.text="首次注册会生成专属登录密钥。换设备登录需用户名和密钥，仓库仍保存在本机。"
	else:
		status.text="加入好友的房间，或按当前地图和难度建房。"
		inbox_left=0
	refresh()

func sign_out() -> void:
	if operation!="" or sock:return
	if get_tree().has_meta("client_account"):
		get_tree().remove_meta("client_account")
		get_tree().change_scene_to_file("res://client_login.tscn")
		return
	user.text=account
	account=""
	secret=""
	login_key.clear()
	login_file.clear()
	login_file.save(game.profile_path+".coop")
	open()

func refresh() -> void:
	for c in account_controls:
		c.visible=account.is_empty()
	key_copy.visible=not account.is_empty() and not joined
	logout.visible=key_copy.visible
	for i in party_controls.size():
		party_controls[i].visible=not account.is_empty() and (joined if i==3 else not joined)
		party_controls[i].set("editable" if i==0 else "disabled",sock==null if i==0 else (sock!=null and not joined))
	go.visible=joined and host_name==account
	if not joined:
		roster.visible=false
	else:
		roster.visible=true
	for c in account_controls:
		if c is Button:c.disabled=not operation.is_empty()
		if c is LineEdit:c.editable=operation.is_empty()

func leave_panel() -> void:
	if active: return
	disconnect_room()
	box.hide()
	game.logistics.search.show()

func auth(op:String) -> void:
	if operation!="":return
	var n:=user.text.strip_edges()
	if n.length()<2:
		status.text="用户名至少需要两个字。"
		return
	request(op,{"name":n,"key":login_key.text.strip_edges()})

func request(op:String,body:Dictionary) -> void:
	if operation!="":return
	operation=op
	if http.request(endpoint+"/"+op,["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify(body))!=OK:
		operation=""
		status.text="无法连接联机服务，单人模式仍可游玩。"
	refresh()

func response(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray) -> void:
	var op:=operation
	operation=""
	var m=JSON.parse_string(body.get_string_from_utf8()) if not body.is_empty() else null
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200 or not m is Dictionary:
		status.text=str(m.get("error","联机服务暂不可用")) if m is Dictionary else "联机服务暂不可用，请检查网络。"
		refresh()
		return
	if op in ["register","login"]:
		account=user.text.strip_edges()
		secret=m.key if op=="register" else login_key.text.strip_edges()
		login_file.set_value("account","name",account)
		login_file.set_value("account","key",secret)
		var saved:=login_file.save(game.profile_path+".coop")==OK
		status.text=("已登录：%s。请复制并保管登录密钥。"%account) if saved else "未能记住账号，请立即复制登录密钥。"
	if m.has("mail") and game.state=="logistics" and game.profile.data.pending.is_empty():
		var ids:=claim_mail(m.mail)
		if not ids.is_empty():
			request("ack",{"name":account,"key":secret,"ids":ids})
	refresh()

func item_from(raw:Dictionary) -> Dictionary:
	var s:={"uid":str(raw.get("uid",""))}
	for k in ["id","rank","root","node","wear"]:
		if raw.has(k) and raw[k]!=null:s[k]=int(raw[k])
	return s

func claim_mail(rows:Array) -> Array:
	if rows.is_empty():return []
	var next:Dictionary=game.profile.data.duplicate(true)
	var receipts:Dictionary=next.get("coop_returns",{})
	var ids:=[]
	var count:=0
	for row in rows:
		var s:=item_from(row.item)
		if not game.profile.valid_item(s):continue
		ids.append(row.id)
		if not receipts.has(row.id):
			if not next.vault.any(func(v): return v.uid==s.uid):
				next.vault.append(s)
				count+=1
			receipts[row.id]=true
	next.coop_returns=receipts
	if game.profile.commit(next)!=OK:return []
	if count:
		status.text="队友带回的 %d 枚刻印已归还你的仓库。"%count
		game.logistics.show_message(status.text)
	return ids

func connect_room(create:bool) -> void:
	if account=="" or sock!=null:return
	room_id=Crypto.new().generate_random_bytes(4).hex_encode().to_upper() if create else room.text.strip_edges().to_upper()
	if room_id.length()!=8 or not room_id.is_valid_hex_number(false):
		status.text="请输入 8 位房间号。"
		return
	hello={"t":"hello","name":account,"key":secret,"create":create,"map":game.chosen_map,"diff":game.chosen_difficulty}
	sock=WebSocketPeer.new()
	if sock.connect_to_url(endpoint.replace("http","ws")+"/room/"+room_id)!=OK:
		disconnect_room()
		status.text="房间连接失败。"
	else:
		status.text="正在连接房间…"
	refresh()

func send(m:Dictionary) -> void:
	if sock and sock.get_ready_state()==WebSocketPeer.STATE_OPEN:
		sock.send_text(JSON.stringify(m))

func disconnect_room() -> void:
	if sock:sock.close()
	sock=null
	hello.clear()
	joined=false
	active=false
	ending=false
	taking=false
	teammates.clear()
	ally_passages.clear()
	fold_wait=0
	fold_supported=false
	doors_supported=false
	shatter_supported=false
	charge_supported=false
	fruit_supported=false
	bud_wait.clear()
	dragon_hits.clear()
	field_pending.clear()
	guise_supported=false
	needle_supported=false
	seat_supported=false
	passage_supported=false
	curtain_supported=false
	spring_supported=false
	channel_supported=false
	contract_supported=false
	forge_supported=false
	vigil_supported=false
	earth_supported=false
	forest_supported=false
	last_hurt_ticket=-1
	if game!=null:game.vigils.clear()
	room_channels.clear()
	room_springs.clear()
	water_receipt=0
	water_used=0
	water_ack_pending=false
	room_curtains.clear()
	ally_forms.clear()
	ally_pose.clear()
	blade_hits.clear()
	foes.clear()
	warnings.clear()
	foreign_veils.clear()
	veil_serial=0
	shade_headings.clear()
	flashes.clear()
	refresh()

func _process(dt:float) -> void:
	if sock==null:
		if account!="" and game.state=="logistics":
			inbox_left-=dt
			if inbox_left<=0 and operation=="":
				inbox_left=45
				request("inbox",{"name":account,"key":secret})
		return
	sock.poll()
	match sock.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if not hello.is_empty():
				send(hello)
				hello={}
			while sock and sock.get_available_packet_count():
				var m=JSON.parse_string(sock.get_packet().get_string_from_utf8())
				if m is Dictionary: receive(m)
			if active and not ending:
				fold_wait=maxf(0,fold_wait-dt)
				push_left-=dt
				if push_left<=0:
					push_left=0.15
					var zones:=[]
					for f in game.floods:
						if f.has("lanes") or not f.has("r"):continue
						var frozen:bool=f.get("freeze",false)
						var rate:float=0.0 if frozen or f.get("roots",false) else f.get("slow",1.0)
						var silence:bool=frozen or f.get("hold_attack",false)
						if rate<1.0 or silence:zones.append([f.p.x,f.p.y,f.r,rate,int(silence)])
					var m:={"t":"move","p":[roundi(game.player.x),roundi(game.player.y)],"z":zones.slice(0,12)}
					if spring_supported and (not room_springs.is_empty() or water_ack_pending):
						m.water=[game.health,game.max_health(),water_receipt,water_used]
					var veils:=[]
					for f in game.floods:
						if not f.get("veil",false) or f.ttl<=0:continue
						if not f.has("veil_serial"):
							veil_serial+=1
							f.veil_serial=veil_serial
						veils.append([f.veil_serial,f.p.x,f.p.y,f.r,f.ttl])
					if veil_serial>0:m.veils=veils.slice(0,12)
					if not game.night.is_empty():m.shade=roundi(rad_to_deg(game.player.direction_to(game.night.goal).angle()))
					if game.fly_left>0:
						m.lift=roundi(game.art.flight_height(game.wing_pose_time()))
						m.wings=game.wing.get("mode","")=="upkeep"
					elif game.mountain.rank==9 and game.guise.is_empty():
						m.brace=[roundi(rad_to_deg(game.mountain.axis.angle())),mini(4,floori((game.mountain.held+0.000001)*4/game.mountain.RULES[9].wait))]
					if game.swords.dragons.has(account):
						m.aim=[game.swords.target.x,game.swords.target.y]
						m.moveSpeed=game.movement_speed()
					if fold_wait<=0 and game.voyage.get("phase","")!="landing":
						send(m)
						if m.has("water"):water_ack_pending=false
					if not blade_hits.is_empty():
						send({"t":"blade_hits","hits":blade_hits})
						blade_hits.clear()
					while not dragon_hits.is_empty():
						send({"t":"dragon_hits","hits":dragon_hits.slice(0,48)})
						dragon_hits=dragon_hits.slice(48)
		WebSocketPeer.STATE_CLOSED:
			if active:
				end_local("abandoned")
				game.logistics.show_message("联机中断，本次出战未撤离")
			else:
				if not status.text.begins_with("房间："):status.text="无法连接房间，请检查网络后重试。"
				disconnect_room()

func receive(m:Dictionary) -> void:
	match m.t:
		"error":status.text="房间："+str(m.message)
		"lobby":
			host_name=m.host
			go.disabled=m.team.size()<2 or m.team.any(func(v):return not v[1])
			var names:=[]
			for p in m.team:names.append(str(p[0])+("（房主）" if p[0]==host_name else ""))
			roster.text="房间 "+room_id+"    "+game.Maps.NAMES[int(m.map)]+" · "+game.Maps.DIFFICULTIES[int(m.diff)].name+"\n"+"  /  ".join(names)
			if not joined:
				var gear:=[]
				for slot in game.LogisticsSave.RISK_SLOTS:
					var s:Dictionary=game.profile.find_item(game.profile.data.plan[slot])
					if not s.is_empty():gear.append(item_from(s))
				var protected_item:Dictionary=game.profile.find_item(game.profile.data.plan[3])
				send({"t":"ready","gear":gear,"sealed":item_from(protected_item) if not protected_item.is_empty() else null})
			joined=true
			status.text="等待房主出发（2 至 4 人）。资源共用，法力球每人一份。"
			refresh()
		"start":
			fold_supported=m.get("fold",false)
			doors_supported=m.get("doors",false)
			shatter_supported=m.get("shatter",false)
			charge_supported=m.get("charge",false)
			fruit_supported=m.get("buds",false)
			guise_supported=m.get("witness",false)
			needle_supported=m.get("needle",false)
			seat_supported=m.get("seats",false)
			passage_supported=m.get("passage",false)
			curtain_supported=m.get("curtain",false)
			spring_supported=m.get("spring",false)
			channel_supported=m.get("channel",false)
			contract_supported=m.get("contract",false)
			forge_supported=m.get("forge",false)
			vigil_supported=m.get("vigil",false)
			earth_supported=m.get("earth",false)
			forest_supported=m.get("forest",false)
			game.chosen_map=int(m.map)
			game.chosen_difficulty=int(m.diff)
			game.map_objective={}
			game.deploy()
			if game.state!="play":
				leave_panel()
				return
			active=true
			if vigil_supported:send({"t":"vigil_ready"})
			if earth_supported:send({"t":"earth_ready"})
			if forest_supported:send({"t":"forest_ready"})
			box.hide()
			for s in game.raid_loot():
				for e in m.gear:
					if s.uid==e.item.uid:
						s.net_id=int(e.id)
						s.net_owner=account
			for e in game.enemies:foes[e.id]=e
		"passage_reply":
			var v:Dictionary=game.voyage
			if not active or ending or v.is_empty() or v.seq!=int(m.seq):return
			if m.has("error"):
				v.clear()
				game.say("远渡中断 · "+m.error)
			elif m.op=="start" and v.phase=="starting":v.phase="hold"
			elif m.op=="land" and v.phase=="landing" and game.health>0:
				game.arrive_voyage(Vector2(m.p[0],m.p[1]))
				push_left=0
		"folded","fold_denied":
			if not active:return
			fold_wait=0
			var slot:=int(m.slot)
			var gate:Dictionary=game.anchors.get(slot,{})
			if gate.get("uid","")!=m.uid:return
			if m.t=="folded":
				game.finish_fold(slot,game.sealed if slot==3 else game.slots[slot],Vector2(m.p[0],m.p[1]))
			else:
				if m.op=="mark":
					game.restore_energy(gate.get("paid",0))
					game.casts[slot]=0
					game.anchors.erase(slot)
				game.say(m.message)
		"state":
			if not active:return
			game.remaining=m.left
			var previous:=teammates
			teammates={}
			foreign_veils.clear()
			room_springs.clear()
			room_channels.clear()
			for row in m.get("channels",[]):
				var river:Dictionary=game.Catalog.Program.Channel.make(int(row[0]),Vector2(row[1],row[2]),Vector2.from_angle(row[3]))
				river.merge({"depth":float(row[4]),"ttl":float(row[5]),"steer":int(row[6])},true)
				room_channels.append(river)
			for row in m.get("springs",[]):
				var well:Dictionary=game.Catalog.Program.Spring.make(int(row[0]),Vector2(row[1],row[2]))
				well.merge({"water":float(row[3]),"ttl":float(row[4]),"owner":row[5]},true)
				room_springs.append(well)
			for row in m.get("water",[]):
				if row[0]!=account:game.spring_flow(Vector2(row[1],row[2]),Vector2(row[3],row[4]),row[5],"spring_"+str(row[0]))
			room_curtains.clear()
			for v in m.get("curtains",[]):
				var edges:=PackedVector2Array()
				for i in range(3,v.size(),2):edges.append(Vector2(v[i],v[i+1]))
				room_curtains.append({"rank":int(v[0]),"end":Time.get_ticks_msec()+v[1]*1000,"edges":edges,"own":v[2]==account,"ttl":v[1]})
			shade_headings.clear()
			for v in m.get("veils",[]):
				if v[0]!=account:foreign_veils.append({"owner":v[0],"p":Vector2(v[1],v[2]),"r":v[3],"ttl":v[4],"end":Time.get_ticks_msec()+v[4]*1000})
			for s in m.get("shades",[]):
				if s[0]!=account:shade_headings[s[0]]=deg_to_rad(s[1])
			for p in m.team:
				if p[0]!=account:
					var foot:=Vector2(p[1],p[2])
					var travel:Vector2=foot-previous.get(p[0],foot)
					var face:int=ally_pose.get(p[0],[1,false])[0] if absf(travel.x)<0.5 else int(signf(travel.x))
					ally_pose[p[0]]=[face,travel.length_squared()>0.25,clampf(float(p[4]),0,10) if p.size()>4 else 0.0,p.size()>5 and p[5]==true]
					if p.size()>6:ally_pose[p[0]].append(p[6])
					teammates[p[0]]=foot
					if p.size()>3 and p[3] is Array and p[3].size()>=2 and game.swords.dragons.has(p[0]):
						var ally_dragon=game.swords.dragons[p[0]]
						ally_dragon.goal=Vector2(p[3][0],p[3][1])
						if p[3].size()>2:ally_dragon.remote_move_speed=float(p[3][2])
			ally_passages.clear()
			for row in m.get("passages",[]):
				if teammates.has(row[0]):ally_passages.append({"origin":teammates[row[0]],"point":Vector2(row[1],row[2]),"hold":row[3],"elapsed":maxf(0,row[3]-row[4]),"observed":game.clock})
			for f in m.foes:
				var e:Dictionary=foes.get(int(f[0]),{})
				if not e.is_empty():
					e.face=1 if f[1]>=e.p.x else -1
					e.p=Vector2(f[1],f[2])
					e.hp=f[3]
					if e.hp>=e.max_hp:e.erase("hunt_spent")
		"sow":
			if active:
				if m.get("landed",false):game.release_iron(m.points,m.owner,m.power,int(m.get("firstBlade",0)))
				else:game.swords.sow(m.points,m.owner,m.power,false,int(m.get("firstBlade",0)),m.get("rain",false))
		"void_wave":
			if active:
				var s=game.void_ball
				if m.name!=account:s.allies[m.name]={"p":Vector2(m.p[0],m.p[1]),"r":m.r,"until":game.clock+.8}
				elif s.rank>0 and s.seq==int(m.seq):s.mass+=m.growth
		"bolt_blade":
			if active:game.swords.remove_room_blade(int(m.id))
		"shattered":
			if not active or not game.swords.dragons.has(m.owner):return
			var dragon=game.swords.dragons[m.owner]
			for id in m.get("missed",[]):dragon.pending.erase(int(id))
			dragon.shatter(m.lost.map(func(id):return int(id)))
			if dragon.count==0:game.swords.dragons.erase(m.owner)
		"recall":
			if active:
				game.swords.recall(m.owner,Vector2(m.from[0],m.from[1]),Vector2(m.p[0],m.p[1]),m.power,m.points,int(m.get("fresh",9)),m.get("ids",[]))
				if m.owner!=account:
					# Older rooms only send the aim point, never use the spectator's own buffs.
					game.swords.dragons[m.owner].remote_move_speed=float(m.get("moveSpeed",game.MOVE_SPEED))
		"hurt":
			if active and foes.has(int(m.id)):
				var ticket:=int(m.get("ticket",-1))
				if ticket>=0:
					if ticket<=last_hurt_ticket:return
					last_hurt_ticket=ticket
				var e:Dictionary=foes[int(m.id)]
				var origin:Vector2=Vector2(m.from[0],m.from[1]) if m.has("from") else e.p
				game.hit_player(m.amount,origin,game.foe_name(e),int(m.id),ticket,m.get("vigil",{}),float(m.get("earth",0)))
				if game.health<=0:game.finish("dead")
		"wind":
			var old:Dictionary=warnings.get(int(m.id),{})
			warnings[int(m.id)]={"p":Vector2(m.p[0],m.p[1]),"r":m.r,"inner":m.inner,"end":Time.get_ticks_msec()+m.ms,"impact_at":game.clock+m.ms*.001,"ms":m.ms,"stamp":m.get("stamp",-1),"delayed":m.get("delayed",false)}
			if old.has("draft") and old.stamp==m.get("stamp",-1):warnings[int(m.id)].draft=old.draft
		"clear":
			var w:Dictionary=warnings.get(int(m.id),{})
			if w.is_empty() or (m.has("stamp") and m.stamp!=w.stamp):return
			if active and w.has("draft") and m.get("miss",false) and m.has("stamp"):
				var caster:Vector2=foes.get(int(m.id),{}).get("p",w.p)
				game.feather_landing(w,[game.feather.circle(w.p,w.r,w.inner)],caster,true)
			warnings.erase(int(m.id))
		"fx":
			if m.has("coil") and active:
				var rank:=int(m.coil[0])
				if rank in range(2,10) and game.floods.size()<240:
					var life:float=game.Catalog.Program.Coil.FORMS[rank][2]
					game.floods.append({"remote_coil":int(m.coil[1]),"owner":m.owner,"element":"雷","p":Vector2(m.p[0],m.p[1]),"r":24,"ttl":life,"life":life,"color":Color(m.color),"slow":1.0})
				return
			if m.has("coal") and active:
				var rank:=int(m.coal[0])
				if rank not in range(1,10):return
				var c:Array=game.Catalog.Program.CINDERS[rank-1]
				if game.floods.size()<240:game.floods.append({"remote_coal":int(m.coal[1]),"owner":m.owner,"remote_rank":rank,"p":Vector2(m.p[0],m.p[1]),"r":c[2],"ttl":c[3],"life":c[3],"color":Color(m.color),"slow":1.0})
				return
			elif m.has("tide") and active:
				var p:=Vector2(m.from[0],m.from[1])
				var target:=Vector2(m.p[0],m.p[1])
				var rank:=int(m.tide)
				if rank in range(1,9) and game.floods.size()<200:game.launch_tide(p,p.direction_to(target),rank,0,game.Catalog.Program.Tide.depth(p.distance_to(target)))
			elif m.has("sparks") and active:
				if game.shots.size()>240:return
				for ray in m.sparks:
					var shot:={"p":Vector2(m.from[0],m.from[1]),"dir":Vector2.from_angle(ray[0]),"age":(ray[1]-game.MUZZLE_REACH)/game.SHOT_SPEED,"hit":{},"color":Color(m.color),"blade":false,"cosmetic":true,"seeks":m.get("seeks",false)}
					if ray[2]>0:
						shot.bend=ray[2]
						shot.after=Vector2.from_angle(ray[3])
					shot.heat=m.get("heat",0.0)
					if not game.travel_shot(shot,game.MUZZLE_REACH):game.shots.append(shot)
				return
			if m.has("links") and active:
				var points:=PackedVector2Array([Vector2(m.from[0],m.from[1])])
				var loads:=[]
				for v in m.links:
					points.append(Vector2(v[0],v[1]))
					loads.append(v[2])
				game.record_arc(points,loads,Color(m.color),false)
				return
			flashes.append({"a":Vector2(m.from[0],m.from[1]),"b":Vector2(m.p[0],m.p[1]),"color":Color(m.color),"end":Time.get_ticks_msec()+250})
			if flashes.size()>24:flashes.pop_front()
		"guise_changed":
			if not active:return
			if m.form.is_empty():
				if m.name==account:game.guise.clear()
				else:ally_forms.erase(m.name)
			else:
				var form:Dictionary=m.form.duplicate()
				if form.get("aspect","foe") in ["foe","prop"]:form.kind=int(form.kind)
				if form.has("v"):form.v=int(form.v)
				if form.has("id"):form.id=int(form.id)
				if m.name==account:
					if not m.has("mask"):return
					form.rank=int(m.mask.rank)
					form.ref=m.mask.ref
					form.foot=Vector2(m.mask.foot[0],m.mask.foot[1])
					form.seen=m.mask.seen.map(func(id):return int(id))
					if form.ref is float:form.ref=int(form.ref)
					form.until=game.clock+m.span
					game.guise=form
				else:ally_forms[m.name]=form
		"apex_fx":
			if not active:return
			if m.has("coil"):
				for i in range(game.floods.size()-1,-1,-1):
					var f:Dictionary=game.floods[i]
					if f.get("remote_coil",-1)==int(m.coil) and f.get("owner","")==m.owner:game.floods.remove_at(i)
			var path:=PackedVector2Array()
			for p in m.points:path.append(Vector2(p[0],p[1]))
			match m.art:
				"borrow_wind":game.arcs.append({"feather":true,"points":path,"foot":path[-1],"ttl":.48})
				"wind_bend":game.arcs.append({"wind_bend":true,"points":path,"ttl":.45})
				"bolt_step":game.arcs.append({"bolt":true,"points":path,"ttl":.32})
				"mountain":game.arcs.append({"mountain":true,"points":path,"ttl":0.48})
				"afterlight":game.arcs.append({"afterlight":true,"points":path,"ttl":0.7})
				"stoop":game.arcs.append({"stoop":true,"points":path,"ttl":0.45})
				"undertow":game.launch_tide(path[0],path[0].direction_to(path[1]),9,0,144)
				"grove","grove_path":
					var rank:=9 if m.art=="grove" else int(m.get("stack",0))
					if rank in range(2,10) and path.size()>=2 and path.size()%2==0:
						game.arcs.append({"grove":game.Catalog.Program.Roots.footprint(path,rank),"ttl":0.7})
				"borrow_dawn":game.arcs.append({"clockface":true,"points":path,"ttl":0.8,"color":Color("#b7ddd6"),"count":clampi(int(m.get("stack",1)),1,3)})
				"blood_debt":game.arcs.append({"points":path,"ttl":game.BLOOD_RETURN,"color":Color("#f38d9f")})
				"circuit":game.arcs.append({"circuit":true,"coil_rank":int(m.stack) if m.has("coil") else 9,"points":path,"ttl":0.6,"color":Color("#f6ed8b")})
				"coil_wire":game.record_arc(path,[],Color("#f6ed8b"),false)
				"sun_lock":game.arcs.append({"sunbeam":true,"points":path,"ttl":game.Details.BEACON.flash,"stack":int(m.get("stack",0)),"color":Color("#fff0c0")})
		"cinder_fx":
			if not active:return
			var source:=Vector2(m.p[0],m.p[1])
			if m.has("coal"):
				for i in range(game.arcs.size()-1,-1,-1):
					var arc:Dictionary=game.arcs[i]
					if arc.get("coal",-1)==int(m.coal) and arc.get("owner","")==m.owner:game.arcs.remove_at(i)
				for f in game.floods:
					if f.get("remote_coal",-1)==int(m.coal) and f.get("owner","")==m.owner:
						game.floods.erase(f)
						break
			for point in m.get("wicks",[]):
				var tip:=Vector2(point[0],point[1])
				var span:float=source.distance_to(tip)/game.Catalog.Program.Cinder.SPEED
				if span>0 and span<=.601:game.arcs.append({"wick":span,"ttl":span,"points":[source,tip],"coal":int(point[2]),"owner":m.owner})
			var ash:={"p":source,"r":m.r,"scorch":true,"slow":1.0,"color":Color("#ff9864"),"ttl":game.SCORCH_SPAN}
			if m.has("kiln"):ash.kiln=m.kiln
			game.floods.append(ash)
		"prop_hp":
			for prop in game.props:
				if prop.get("prop_id",-1)==int(m.id) and prop.has("hp"):
					game.set_prop_hp(prop,m.hp)
					break
		"shutter_retired":
			for w in game.walls:
				if w.get("door","")==m.uid and w.get("owner","")==m.name:w.erase("door")
		"bud_state":
			if not active:return
			var id:=int(m.id)
			var same:Array=game.floods.filter(func(f):return f.get("shared_bud",-1)==id)
			if m.get("gone",false):
				if not same.is_empty():game.floods.erase(same[0])
				return
			var lamp:Dictionary=game.new_bud(Vector2(m.p[0],m.p[1]),int(m.rank)) if same.is_empty() else same[0]
			lamp.merge({"shared_bud":id,"ttl":float(m.ttl),"picked":int(m.picked),"used":float(m.used)},true)
			if m.has("cut"):lamp.cut=float(m.cut)
			if same.is_empty():game.floods.append(lamp)
		"bud_receipt":
			var id:=int(m.id)
			var manual:bool=bud_wait.get(id,0)>1
			if not active or not bud_wait.erase(id):return
			if m.heal>0:
				game.restore_health(float(m.heal),"bud")
				game.cue("bud_pick")
			else:
				if manual:game.say(m.get("reason","未能采收"))
				for lamp in game.floods:
					if lamp.get("shared_bud",-1)==id:lamp.retry=game.clock+0.35
		"needle_fx":
			if active:game.needle_flash(Vector2(m.p[0],m.p[1]),int(m.rank))
		"seats_fx":
			if not active:return
			var rows:=[]
			for v in m.rows:
				var dest:=Vector2(v[3],v[4])
				if foes.has(int(v[0])):foes[int(v[0])].p=dest
				rows.append({"from":Vector2(v[1],v[2]),"to":dest})
			game.seat_flash(rows)
		"spring_grant":
			if not active or ending or int(m.id)<=water_receipt:return
			water_receipt=int(m.id)
			water_used=0
			water_ack_pending=true
			var well:Dictionary=game.Catalog.Program.Spring.make(int(m.rank),Vector2(m.p[0],m.p[1]))
			var r:Dictionary=game.Catalog.Program.Spring.forms[str(int(m.rank))]
			var missing:float=game.max_health()-game.health
			if game.state=="play" and game.health<=game.max_health()*r.get("critical",1.0) and missing>=r.get("portion",0) and game.Catalog.Program.Spring.within(game,well,game.player):
				water_used=game.drink_spring(float(m.amount),well.p)
			push_left=0
		"contract_fx":
			if not active:return
			var sources:=PackedVector2Array()
			for row in m.hits:
				var spot:=Vector2(row[1],row[2])
				sources.append(spot)
				game.hit_label(str(int(row[0])),spot,float(row[3]),Color("#ffcf99"))
			game.contract_flash(sources,Vector2(m.p[0],m.p[1]),m.rank)
		"forest_plant":
			if active:game.forest.plant(game,int(m.rank),Vector2(m.p[0],m.p[1]),m.owner,int(m.id))
		"forest_wake":
			if not active:return
			var ids:Dictionary={}
			for id in m.ids:ids[int(id)]=true
			for tree in game.props.duplicate():
				if ids.has(tree.get("prop_id",-1)):game.forest.wake(game,tree,m.owner)
			if m.owner==account:game.say("%d 棵树应召"%ids.size())
		"forest_walk":
			if not active:return
			var frame:Dictionary={}
			for row in m.rows:frame[int(row[0])]=row
			for i in range(game.forest.walkers.size()-1,-1,-1):
				var w:Dictionary=game.forest.walkers[i];var row:Array=frame.get(w.prop_id,[])
				if not row.is_empty():
					var foot:=Vector2(row[1],row[2]);w.stride+=w.p.distance_to(foot);w.p=foot;w.hp=row[3];w.face=int(row[4])
					if row.size()>5:
						w.swing_end=game.clock+.32
						game.arcs.append({"wood_strike":true,"points":PackedVector2Array([foot,Vector2(row[5][0],row[5][1])]),"ttl":.3})
				if row.is_empty() or w.hp<=0:game.forest.walkers.remove_at(i)
		"earth_state":
			if not active:return
			var ward:Dictionary={}
			if not m.get("gone",false):
				ward=game.Catalog.Program.Earth.make(int(m.rank),Vector2(m.p[0],m.p[1]),Vector2(m.axis[0],m.axis[1]),m.uid,m.owner)
				ward.merge({"ttl":float(m.ttl),"reserve":float(m.reserve),"foe":int(m.foe)},true)
			game.Catalog.Program.Earth.set_ward(game,m.owner,ward)
		"vigil_on":
			if active:game.Catalog.Program.Vigil.mark(game,int(m.rank),m.owner,m.who,Vector2(m.p[0],m.p[1]),int(m.id))
		"vigil_off":
			if game.vigils.get(m.who,{}).get("id",-1)==int(m.id):
				game.vigils.erase(m.who)
				if m.get("spent",false) and teammates.has(m.who):
					game.arcs.append({"turn_light":true,"points":PackedVector2Array([teammates[m.who]]),"ttl":.65})
		"shutter_result","guise_result","recall_result","bud_result","needle_result","seats_result","curtain_result","spring_result","channel_result","contract_result","forge_result","vigil_result","earth_result","forest_result":
			var request:Dictionary=field_pending.get(m.uid,{})
			if request.is_empty():return
			if m.t in ["seats_result","curtain_result","spring_result","channel_result","contract_result","forge_result","vigil_result","earth_result","forest_result"] and m.seq!=request.get("serial",-1):return
			field_pending.erase(m.uid)
			if m.t=="contract_result" and active and m.get("error","")=="":
				for row in m.spent:
					for w in game.blood_book.wounds:
						if w.ticket==int(row[0]):w.left=minf(w.left,maxf(0,w.lost-float(row[1])))
				game.restore_health(float(m.heal),"blood")
			if m.t=="needle_result" and m.get("continued",false):
				var worn:Dictionary=game.sealed if request.slot==3 else game.slots[request.slot]
				if worn.get("uid","")==m.uid:
					game.casts[request.slot]=maxf(0,game.casts[request.slot]-float(game.Catalog.Program.Needle.rule(9).cd))
			if m.get("error","")!="":
				if request.get("debt",0.0)>0:game.borrowed_time[m.uid]=request.debt
				if request.paid>0 or request.get("debt",0.0)>0:
					game.restore_energy(request.paid)
					var item:Dictionary=game.sealed if request.slot==3 else game.slots[request.slot]
					if item.get("uid","")==m.uid:game.casts[request.slot]=0
				game.say(m.error)
		"wall":
			var p:=Vector2(m.p[0],m.p[1])
			var tile:=Rect2(p-Vector2(6,6),Vector2(12,12))
			var old:Dictionary={}
			for w in game.walls:
				if w.box==tile:
					old=w
					break
			if m.hp<=0:
				game.walls.erase(old)
			elif old.is_empty() or m.get("fresh",false):
				if not old.is_empty():game.walls.erase(old)
				var plate:={"box":tile,"hp":m.hp,"max_hp":m.max,"ttl":m.get("life",game.WALL_LIFE),"color":Color(m.color),"metal":m.metal,"forge":m.get("forge",""),"owner":m.get("owner","")}
				if m.get("permanent",false):
					plate.ttl=INF
					plate.born=game.clock
				if m.has("door"):
					plate.merge({"door":m.door,"axis":Vector2(m.axis[0],m.axis[1]),"gap":Vector2(m.gap[0],m.gap[1])})
					for w in game.walls:
						if w.get("door","")==m.door and w.get("owner","")==plate.owner:w.gap=plate.gap
				game.walls.append(plate)
			else:old.hp=m.hp
			game.nav_dirty=true
		"notice":
			if active:game.say(m.message)
		"kill":
			var e:Dictionary=foes.get(int(m.id),{})
			if not active or e.is_empty():return
			game.enemies.erase(e)
			foes.erase(int(m.id))
			warnings.erase(int(m.id))
			var pos:=Vector2(m.p[0],m.p[1])
			game.defeats.append({"p":pos,"kind":e.kind,"boss":e.get("boss",false),"face":e.face,"age":0.0,"span":0.55})
			if m.killer==account:
				game.kills+=1
				game.kill_rewards(e)
			for i in int(m.mana):
				game.motes.append({"p":pos+Vector2.from_angle(TAU*i/m.mana)*6,"tag":"","amount":5,"born":game.clock})
		"opened":game.chests[int(m.id)].open=true
		"prize":
			if m.get("shards",0)>0:game.record_shard(m.tag,int(m.shards))
			if not str(m.get("recipe","")).is_empty():game.recipe_notes.append(m.recipe)
			if m.get("manual")!=null:game.raid_scrolls.append(m.manual)
			game.say("已领取小队物资")
		"drop":
			var entry:Dictionary=m.entry
			if entry.has("item"):
				var s:=item_from(entry.item)
				if game.profile.valid_item(s):
					s.net_id=int(entry.id)
					s.net_owner=entry.owner
					game.drops.append({"p":Vector2(entry.p[0],entry.p[1]),"item":s})
			elif entry.has("shard"):
				game.motes.append({"p":Vector2(entry.p[0],entry.p[1]),"tag":entry.shard,"amount":1,"born":game.clock,"shared":int(entry.id)})
		"remove":
			game.drops.assign(game.drops.filter(func(d):return d.item.get("net_id",-1)!=int(m.id)))
			game.motes.assign(game.motes.filter(func(v):return v.get("shared",-1)!=int(m.id)))
		"taken":
			var s:=item_from(m.entry.item)
			s.net_id=int(m.entry.id)
			s.net_owner=m.entry.owner
			game.bag[int(m.slot)]=s
			taking=false
			game.say(("代带 · "+s.net_owner+" 的刻印") if foreign(s) else ("拾取 "+game.seal_name(s)))
		"deny":
			ending=false
			taking=false
			game.say(m.message)
		"departed":
			teammates.erase(m.name)
			ally_pose.erase(m.name)
			game.swords.dragons.erase(m.name)
			game.say(str(m.name)+(" 已撤离" if m.reason=="escaped" else " 已离场"))
		"end":
			end_local(m.reason)
			if not m.rescued.is_empty():game.logistics.show_message("代带刻印已寄回原主")

func foreign(item:Dictionary) -> bool:
	return item.get("net_owner",account)!=account and item.get("net_owner","")!=""

func take(drop:Dictionary,index:int) -> void:
	if taking:return
	taking=true
	send({"t":"take","id":drop.item.net_id,"slot":index,"swap":game.bag[index].get("net_id",0)})

func end_local(reason:String) -> void:
	for i in range(8):
		var s:Dictionary=game.item_at(i)
		if foreign(s):
			game.place_item(i,{})
		else:
			s.erase("net_owner")
			s.erase("net_id")
	disconnect_room()
	game.finish(reason)
	inbox_left=1
func apex_effect(art:String,points:PackedVector2Array,stack:=0,coil:=-1,blade:=0) -> void:
	var pairs:=[]
	for p in points:pairs.append([p.x,p.y])
	var msg:={"t":"apex_fx","art":art,"points":pairs,"stack":stack}
	if coil>=0:msg.coil=coil
	if blade>0:msg.blade=blade
	send(msg)

func needle_beat(id:int) -> Dictionary:
	var w:Dictionary=warnings.get(id,{})
	if w.is_empty() or w.end<=Time.get_ticks_msec():return {}
	return {"left":(w.end-Time.get_ticks_msec())/1000.0,"stamp":w.stamp,"delayed":w.delayed}

