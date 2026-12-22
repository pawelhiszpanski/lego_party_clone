extends "res://deck.gd"

const Pad = preload("res://pad.gd")
const AQUA = Color("79f6ff")
const GOLD = Color("ffbf54")
var pads = []
var crew = {}
var selected = 0
var demo = "--demo" in OS.get_cmdline_user_args()
var shots = "--shots" in OS.get_cmdline_user_args()
var t = 0.
var launch = -1.
var phase = 0
var peer = StreamPeerTCP.new()
var buffer = PackedByteArray()
var retry = 0.
var last_state = -5.
var hud = CanvasLayer.new()
var font = FontFile.new()
var cards = []
var info
var pin
var address
var qr
var flash
var status
var join_url = ""
var sample = 0
var frames = 0
var start_ms = 0

func _ready():
	if not shots: Engine.max_fps = 60
	seed(737)
	build_deck()
	for i in 4:
		var pad = Pad.new()
		add_child(pad)
		pad.offset = i*2.35
		pad.position.x = (i-1.5)*2.87
		pads.append(pad)
	build_hud()
	if demo:
		for i in (1 if shots else 4): toggle(i)
	refresh()
	start_ms = Time.get_ticks_msec()

func panel(x,y,w,h):
	var p = Panel.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color("090e2ee9")
	style.border_color = Color("698cff84")
	style.set_border_width_all(2)
	style.set_corner_radius_all(23)
	p.add_theme_stylebox_override("panel",style)
	hud.add_child(p)
	p.position = Vector2(x,y)
	p.size = Vector2(w,h)
	return p

func label(parent,x,y,w,sz,caption="",color=Color.WHITE,slant=false):
	var l = Label.new()
	var f = FontVariation.new()
	f.base_font = font
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"):900 if slant else 680}
	if slant: f.variation_transform = Transform2D(Vector2.RIGHT,Vector2(-.21,1),Vector2.ZERO)
	l.add_theme_font_override("font",f)
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_shadow_color",Color("101136"))
	l.add_theme_constant_override("shadow_offset_y",5 if slant else 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.position = Vector2(x,y)
	l.size.x = w
	l.modulate = color
	l.text = caption
	parent.add_child(l)
	return l

func build_hud():
	font.load_dynamic_font("res://Exo.ttf")
	add_child(hud)
	label(hud,30,17,376,78,"COSMIC",Color.WHITE,true)
	label(hud,58,87,348,82,"PARTY",GOLD,true)
	info = label(panel(49,205,365,57),0,10,365,25,"",AQUA)
	for i in 4:
		var p = panel(92+i*359,705,339,110)
		cards.append([p,label(p,10,6,319,35),label(p,3,61,333,23)])
	if not demo:
		var p = panel(1003,32,552,239)
		label(p,0,15,316,24,"ZESKANUJ I DOŁĄCZ",AQUA)
		pin = label(p,0,59,316,53,"PIN  —",GOLD)
		address = label(p,0,155,316,24)
		qr = TextureRect.new()
		p.add_child(qr)
		qr.position = Vector2(319,12)
		qr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		qr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		qr.size = Vector2(215,215)
	status = label(panel(241,838,1118,49),0,7,1118,23,"",AQUA)
	flash = ColorRect.new()
	hud.add_child(flash)
	flash.size = Vector2(1600,900)
	flash.color.a = 0

func refresh(host=-1,rounds=5):
	if demo and crew.size(): host = crew.keys().min()
	info.text = "ZAŁOGA   %d / 4     •     RUNDY   %d" % [crew.size(),rounds]
	for i in 4:
		var p = crew.get(i,{})
		pads[i].update_player(p)
		var c = cards[i]
		c[1].text = p.get("name","Miejsce %d"%(i+1))
		c[1].add_theme_font_size_override("font_size",min(35, int(505./c[1].text.length())))
		var ready_now = p.get("ready",false)
		c[2].text = ("HOST   •   " if i==host else "")+("GOTOWY" if ready_now else ("WOLNE" if not p else "W LOBBY"))
		c[2].modulate = Color("69ffae") if ready_now else AQUA
		c[0].get_theme_stylebox("panel").border_color = GOLD if demo and selected==i else (pads[i].tint if p else Color("476096"))
	if demo:
		status.text = "DEMO     1–4   załoga      Tab   wybór      R   gotowość      C   kolor      F   mina      Spacja   start"

func toggle(i):
	selected = i
	if crew.has(i): crew.erase(i)
	else: crew[i] = {"name":["Nova","Orion","Luna","Atlas"][i],"color":Pad.COLORS.keys()[[0,7,5,3][i]],"face":["smile","wink","surprised","smile"][i],"ready":false}

func _unhandled_key_input(e):
	if not e.pressed or e.echo: return
	if e.keycode == KEY_F11:
		get_window().mode = Window.MODE_FULLSCREEN if get_window().mode==Window.MODE_WINDOWED else Window.MODE_WINDOWED
	if not demo: return
	if e.keycode>=KEY_1 and e.keycode<=KEY_4: toggle(e.keycode-KEY_1)
	if e.keycode==KEY_TAB: selected = (selected+1)%4
	if e.keycode==KEY_SPACE: launch = t
	if crew.has(selected):
		var p = crew[selected]
		if e.keycode==KEY_R: p.ready = not p.ready
		if e.keycode==KEY_C:
			var colors = Pad.COLORS.keys()
			p.color = colors[(colors.find(p.color)+1)%8]
		if e.keycode==KEY_F:
			var faces = ["smile","wink","surprised"]
			p.face = faces[(faces.find(p.face)+1)%3]
	refresh()

func room(state):
	var url = state.controller_url
	pin.text = "PIN  "+state.pin
	address.text = url.trim_prefix("http://").trim_suffix("/") if url else "Ustaw CONTROLLER_IP"
	var link = url+"?pin="+state.pin if url else ""
	if link!=join_url:
		join_url = link
		qr.texture = null
		if link:
			var out = []
			var args = OS.get_cmdline_user_args()
			var python = args[args.find("--python")+1] if "--python" in args else "python3"
			var code = "import qrcode,sys,json; q=qrcode.QRCode(); q.add_data(sys.argv[1]); print(json.dumps(q.get_matrix()))"
			var command = [python,"-c",code,link]
			if "--wsl" in args: command = ["wsl.exe","--exec"]+command
			var executable = command.pop_front()
			if OS.execute(executable,command,out)==0:
				var rows = JSON.parse_string(out[0])
				var img = Image.create(rows.size(),rows.size(),false,Image.FORMAT_RGB8)
				for y in rows.size():
					for x in rows.size(): img.set_pixel(x,y,Color.BLACK if rows[y][x] else Color.WHITE)
				qr.texture = ImageTexture.create_from_image(img)
	if phase==0 and state.phase!=0: launch = t
	phase = state.phase
	qr.get_parent().visible = phase==0
	status.text = "Minimum 2 graczy   •   Potwierdź gotowość na telefonie" if phase==0 else "Mecz w toku   •   Ekran 3D obsługuje tylko lobby"
	crew.clear()
	for p in state.players: crew[int(p.id)] = p
	refresh(int(state.match.host),int(state.match.total))

func network():
	peer.poll()
	if t-last_state>3:
		status.text = "Łączenie z serwerem…"
		qr.get_parent().visible = false
		if crew:
			crew.clear()
			refresh()
		if t>=retry:
			peer.disconnect_from_host()
			peer = StreamPeerTCP.new()
			peer.connect_to_host("127.0.0.1",6000)
			buffer.clear()
			retry = t+3
	if peer.get_status()!=StreamPeerTCP.STATUS_CONNECTED: return
	var n = peer.get_available_bytes()
	if not n: return
	var data = peer.get_data(n)
	if data[0]!=OK: return
	buffer.append_array(data[1])
	var end = buffer.rfind(10)
	if end<0: return
	var line = buffer.slice(buffer.rfind(10,end-1)+1,end).get_string_from_utf8()
	buffer = buffer.slice(end+1)
	if line.begins_with("STATE:"):
		var state = JSON.parse_string(line.substr(6))
		if state:
			last_state = t
			room(state)

func _process(dt):
	t += dt
	if not demo: network()
	for pad in pads: pad.animate(dt,t)
	var elapsed = t-launch if launch>=0 else 0.
	var warp = smoothstep(0.,2.15,elapsed)*(1-smoothstep(2.16,2.52,elapsed))
	fly(t,warp)
	if shots and demo and sample==3: camera.fov = 21
	flash.color.a = smoothstep(1.95,2.15,elapsed)*(1-smoothstep(2.47,3.,elapsed))
	if shots: capture()

func capture():
	frames += 1
	var now = Time.get_ticks_msec()
	if now-start_ms<3000 or t<(sample+1)*2.8: return
	print("sample ",sample," fps ",frames*1000./(now-start_ms)," players ",crew.size()," phase ",phase)
	start_ms = now
	frames = 0
	sample += 1
	await RenderingServer.frame_post_draw
	var folder = ProjectSettings.globalize_path("res://../captures/")
	DirAccess.make_dir_recursive_absolute(folder)
	var file = folder.path_join("%s%d.png"%["demo" if demo else "live",sample])
	if get_viewport().get_texture().get_image().save_png(file)!=OK:
		push_error("Cannot save "+file)
	if demo:
		if sample==1:
			for i in range(1,4): toggle(i)
			crew[1].ready = true
			refresh()
		if sample==3:
			camera.position.x = -4.25
			camera.position.y = 2.45
			camera.rotation.x = -.07
			hud.visible = false
		if sample==4: get_tree().quit()
	elif sample==5: get_tree().quit()
