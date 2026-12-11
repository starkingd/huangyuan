extends ColorRect

const Roles = preload("res://role_slots.gd")
const LOGIN := "https://wuxing-bianjing-67026365.pages.dev/coop"
var user := LineEdit.new()
var key := LineEdit.new()
var notice := Label.new()
var submit := Button.new()
var register := Button.new()
var copy := Button.new()
var http := HTTPRequest.new()
var operation := ""

func _ready() -> void:
	# Keep the web demo's established offline entry and editor playtests.
	if not OS.has_feature("windows") or OS.has_feature("editor"):
		for n in [user,key,notice,submit,register,copy,http]:n.free()
		get_tree().change_scene_to_file.call_deferred("res://role_select.tscn")
		return
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	theme=Theme.new()
	theme.default_font=preload("res://fonts/game-ui.ttf")
	theme.default_font_size=11
	var title:=Label.new()
	title.text="五行边境"
	title.add_theme_font_size_override("font_size",24)
	title.modulate=Color("#efc86f")
	place(title,64,18,180,32)
	var heading:=Label.new()
	heading.text="账号登录"
	place(heading,65,53,140,20)
	user.placeholder_text="用户名"
	user.max_length=16
	key.placeholder_text="登录密钥"
	key.max_length=64
	key.secret=true
	place(user,64,81,352,26)
	place(key,64,115,352,26)
	submit.text="登录"
	register.text="注册新账号"
	copy.text="复制新密钥"
	place(submit,64,154,108,26)
	place(register,180,154,113,26)
	place(copy,301,154,115,26)
	copy.hide()
	submit.pressed.connect(func(): request("login"))
	register.pressed.connect(func(): request("register"))
	copy.pressed.connect(func(): DisplayServer.clipboard_set(key.text);notice.text="已复制密钥，请妥善保管，再点击登录。")
	key.text_submitted.connect(func(_s):request("login"))
	user.text_submitted.connect(func(_s):key.grab_focus())
	notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	place(notice,64,193,352,54)
	notice.text="使用联机账号登录。角色和仓库仍保存在本机。"
	var leave:=Button.new()
	leave.text="退出"
	place(leave,377,23,40,21)
	leave.pressed.connect(func():get_tree().quit())
	add_child(http)
	http.timeout=15
	http.max_redirects=0
	http.body_size_limit=524288
	http.request_completed.connect(completed)
	var cfg:=ConfigFile.new()
	if cfg.load(Roles.BINDING)==OK:
		user.text=cfg.get_value("client","last","")
	if user.text.is_empty():
		for path in Roles.PATHS:
			if cfg.load(path+".coop")==OK:
				user.text=cfg.get_value("account","name","")
				if not user.text.is_empty():break
	fill_legacy_key(user.text)
	user.focus_exited.connect(func():fill_legacy_key(user.text))

func place(c:Control,x:int,y:int,w:int,h:int) -> void:
	add_child(c)
	c.position=Vector2(x,y)
	c.size=Vector2(w,h)

func fill_legacy_key(name_text:String) -> void:
	if not key.text.is_empty():return
	for path in Roles.PATHS:
		var cfg:=ConfigFile.new()
		if cfg.load(path+".coop")==OK and cfg.get_value("account","name","")==name_text:
			key.text=cfg.get_value("account","key","")
			return

func request(op:String) -> void:
	if operation!="":return
	var n:=user.text.strip_edges()
	if n.length()<2 or (op=="login" and key.text.strip_edges().length()!=64):
		notice.text="请输入用户名和完整的登录密钥。" if op=="login" else "用户名需要 2 至 16 个字符。"
		return
	operation=op
	var payload:={"name":n}
	if op=="login":payload.key=key.text.strip_edges()
	busy(true)
	notice.text="正在连接账号服务器…"
	if http.request(LOGIN+"/"+op,["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify(payload))!=OK:
		operation=""
		busy(false)
		notice.text="无法连接账号服务器，请稍后重试。"

func busy(value:bool) -> void:
	for b in [submit,register,copy]:b.disabled=value
	user.editable=not value
	key.editable=not value

func completed(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray) -> void:
	var op:=operation
	operation=""
	busy(false)
	var m=JSON.parse_string(body.get_string_from_utf8()) if not body.is_empty() else null
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200 or not m is Dictionary:
		notice.text=str(m.get("error","登录失败，请重试。")) if m is Dictionary else "无法验证账号，请检查网络后重试。"
		return
	if op=="register" and str(m.get("key","")).length()==64:
		key.text=m.key
		copy.show()
		notice.text="账号已创建。请先复制并保存登录密钥，今后登录仍需使用。"
	elif op=="login" and m.get("mail") is Array:
		var n:=user.text.strip_edges()
		if Roles.bind_account(n)!=OK:
			notice.text="本地角色目录不可写，原存档未修改。"
			return
		get_tree().set_meta("client_account",{"name":n,"key":key.text.strip_edges()})
		get_tree().change_scene_to_file("res://role_select.tscn")
	else:notice.text="账号服务器返回异常，请重试。"
