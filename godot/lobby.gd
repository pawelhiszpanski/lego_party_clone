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
var orbit = preload("res://orbit.gd").new()
var coins = preload("res://coins.gd").new()
var pong = preload("res://pong.gd").new()
var polygon = preload("res://polygon_pong.gd").new()
var potato = preload("res://hot_potato.gd").new()
var chase = preload("res://crown.gd").new()
var rocket = preload("res://rocket.gd").new()
var shop = preload("res://shop.gd").new()
var rescue = preload("res://rescue.gd").new()
var alien = preload("res://alien.gd").new()
var skyline = preload("res://sky_stack.gd").new()
var climb = preload("res://lava.gd").new()
var frost = preload("res://frost.gd").new()
var pixel = preload("res://pixel.gd").new()
var course = preload("res://course.gd").new()
var tower = preload("res://tower.gd").new()
var trails = preload("res://light_trails.gd").new()
var battle = preload("res://blaster.gd").new()
var racers = preload("res://racers.gd").new()
var rush = preload("res://color_rush.gd").new()
var sumo = preload("res://sumo.gd").new()
var platforms = preload("res://falling_floor.gd").new()
var podium = preload("res://podium.gd").new()
var display
var overlay = preload("res://match_hud.gd").new()
var rehearsal = preload("res://demo_round.gd").new()
var hud = CanvasLayer.new()
var options = preload("res://lobby_options.gd").new()
var sound = preload("res://sound.gd").new()
var scan_prompt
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
	add_child(orbit)
	orbit.build(sky.albedo_texture)
	orbit.visible = false
	add_child(coins)
	coins.build(sky.albedo_texture,camera.environment)
	add_child(pong)
	pong.build(sky.albedo_texture,camera.environment)
	overlay.court = pong
	add_child(polygon)
	polygon.build(sky.albedo_texture,camera.environment)
	add_child(potato)
	potato.build(sky.albedo_texture,camera.environment)
	for board in [chase,climb,rocket,shop,rescue,alien,skyline]:
		add_child(board)
		board.build(sky.albedo_texture,camera.environment)
	add_child(frost)
	frost.build(sky.albedo_texture,camera.environment)
	add_child(pixel)
	pixel.build(sky.albedo_texture,camera.environment)
	add_child(course)
	course.build(sky.albedo_texture,camera.environment)
	add_child(tower)
	tower.build(sky.albedo_texture,camera.environment)
	add_child(trails)
	trails.build(sky.albedo_texture,camera.environment)
	add_child(battle)
	battle.build(sky.albedo_texture,camera.environment)
	add_child(racers)
	racers.build(sky.albedo_texture,camera.environment)
	add_child(rush)
	rush.build(sky.albedo_texture,camera.environment)
	add_child(sumo)
	sumo.build(sky.albedo_texture,camera.environment)
	add_child(platforms)
	platforms.build(sky.albedo_texture,camera.environment)
	add_child(podium)
	podium.build(sky.albedo_texture,camera.environment)
	overlay.podium = podium
	camera.current = true
	for i in 4:
		var pad = Pad.new()
		add_child(pad)
		pad.offset = i*2.35
		pad.position.x = (i-1.5)*2.87
		pads.append(pad)
	add_child(sound)
	options.setup(font,not shots and not OS.get_cmdline_args().has("--script"))
	options.changed.connect(apply_options)
	sound.silence(options.muted)
	build_hud()
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(overlay)
	overlay.setup(font)
	overlay.visible = false
	if not demo:
		display = preload("res://display_client.gd").new()
		display.snapshot.connect(room)
		display.offline.connect(disconnected)
		add_child(display)
		disconnected()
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
	hud.add_child(options)
	label(hud,30,17,376,78,"COSMIC",Color.WHITE,true)
	label(hud,58,87,348,82,"PARTY",GOLD,true)
	info = label(panel(618,107,365,57),0,10,365,25,"",AQUA)
	for i in 4:
		var p = panel(92+i*359,705,339,110)
		cards.append([p,label(p,10,6,319,35),label(p,3,61,333,23)])
	if not demo:
		var p = panel(1140,13,552,239)
		p.scale = Vector2.ONE*.74
		scan_prompt = label(p,0,15,316,24,tr("ZESKANUJ I DOŁĄCZ"),AQUA)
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
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE

func apply_options():
	sound.silence(options.muted)
	if phase!=0: return
	if demo: refresh()
	else:
		scan_prompt.text = tr("ZESKANUJ I DOŁĄCZ")
		if overlay.lost or not overlay.state: disconnected()
		else: room(overlay.state)

func refresh(host=-1,rounds=5):
	if demo and crew.size(): host = crew.keys().min()
	info.text = tr("ZAŁOGA   %d / 4     •     RUNDY   %d") % [crew.size(),rounds]
	for i in 4:
		var p = crew.get(i,{})
		pads[i].update_player(p)
		var c = cards[i]
		c[1].text = p.get("name",tr("Miejsce %d")%(i+1))
		c[1].add_theme_font_size_override("font_size",min(35, int(505./c[1].text.length())))
		var ready_now = p.get("ready",false)
		c[2].text = ("HOST   •   " if i==host else "")+(tr("GOTOWY") if ready_now else (tr("WOLNE") if not p else tr("W LOBBY")))
		c[2].modulate = Color("69ffae") if ready_now else AQUA
		c[0].get_theme_stylebox("panel").border_color = GOLD if demo and selected==i else (pads[i].tint if p else Color("476096"))
	if demo:
		status.text = tr("DEMO   1–4 załoga   Tab wybór   R gotowość   C kolor   F mina   H strój   P podium   Spacja start")

func toggle(i):
	selected = i
	if crew.has(i): crew.erase(i)
	else: crew[i] = {"name":["Nova","Orion","Luna","Atlas"][i],"color":Pad.COLORS.keys()[[0,7,5,3][i]],"face":["smile","wink","surprised","smile"][i],"ready":false}

func _unhandled_key_input(e):
	if not e.pressed or e.echo: return
	if e.keycode==KEY_M: options.toggle_sound()
	if e.keycode==KEY_L and phase==0: options.choose("en" if options.language=="pl" else "pl")
	if e.keycode == KEY_F11:
		get_window().mode = Window.MODE_FULLSCREEN if get_window().mode==Window.MODE_WINDOWED else Window.MODE_WINDOWED
	if not demo: return
	if rehearsal.state:
		if e.keycode==KEY_ESCAPE:
			rehearsal.state = null
		elif rehearsal.state.phase==6 and rehearsal.state.match.lobby_ready and e.keycode==KEY_SPACE:
			rehearsal.start(crew)
		elif rehearsal.state.get("practice",false) and e.keycode==KEY_R and not rehearsal.state.flight_ticks:
			rehearsal.restart_attempt(true)
		elif rehearsal.state.phase in [18,19,20,21,22,23,24] and not rehearsal.state.countdown_ticks:
			if e.keycode==KEY_SPACE: rehearsal.action_demo.action = true
		elif rehearsal.state.phase==17 and not rehearsal.state.countdown_ticks:
			if e.keycode==KEY_SPACE: rehearsal.ice_demo.lock = true
		elif rehearsal.state.phase==16 and not rehearsal.state.countdown_ticks:
			var moves = {KEY_UP:-5,KEY_DOWN:5,KEY_LEFT:-1,KEY_RIGHT:1,KEY_SPACE:0}
			if moves.has(e.keycode):
				rehearsal.pixel_demo.human = selected
				for p in rehearsal.state.players:
					if p.id==selected: rehearsal.pixel_demo.action(rehearsal.state,p,moves[e.keycode])
		elif rehearsal.state.phase==15 and not rehearsal.state.countdown_ticks:
			if e.keycode==KEY_SPACE: rehearsal.run_demo.jump = true
		elif rehearsal.state.phase==14 and not rehearsal.state.countdown_ticks:
			if e.keycode==KEY_E: rehearsal.tower_demo.pick = true
			if e.keycode==KEY_SPACE: rehearsal.tower_demo.charge = true
		elif rehearsal.state.phase==13 and not rehearsal.state.countdown_ticks:
			if e.keycode in [KEY_LEFT,KEY_RIGHT]:
				rehearsal.trail_demo.turn(rehearsal.state,selected,-1 if e.keycode==KEY_LEFT else 1)
		elif rehearsal.state.phase==11 and e.keycode==KEY_E and not rehearsal.state.countdown_ticks:
			rehearsal.race_demo.fire = true
		elif rehearsal.state.phase==1:
			var id = e.keycode-KEY_1
			if crew.has(id): selected = id
			if e.keycode>=KEY_A and e.keycode<=KEY_D:
				rehearsal.state.votes[selected] = e.keycode-KEY_A
			if e.keycode==KEY_SPACE:
				launch = -1.
				rehearsal.resolve()
		return
	if e.keycode>=KEY_1 and e.keycode<=KEY_4: toggle(e.keycode-KEY_1)
	if e.keycode==KEY_TAB: selected = (selected+1)%4
	if e.keycode==KEY_P and crew:
		rehearsal.start(crew)
		rehearsal.finale(true)
		return
	if e.keycode==KEY_SPACE and crew:
		if not crew.has(selected): selected = crew.keys().min()
		rehearsal.start(crew)
		launch = t
	if crew.has(selected):
		var p = crew[selected]
		if e.keycode==KEY_R: p.ready = not p.ready
		if e.keycode==KEY_C:
			var colors = Pad.COLORS.keys()
			p.color = colors[(colors.find(p.color)+1)%8]
		if e.keycode==KEY_H:
			p.hat = Pad.HATS[(Pad.HATS.find(p.get("hat","none"))+1)%Pad.HATS.size()]
		if e.keycode==KEY_F:
			var faces = ["smile","wink","surprised"]
			p.face = faces[(faces.find(p.face)+1)%3]
	refresh()

func room(state):
	overlay.lost = false
	if phase==0 and state.phase==1 and state.vote_left>=9: launch = t
	state.choices = state.choices.map(func(v): return int(v))
	state.votes = state.votes.map(func(v): return int(v))
	phase = int(state.phase)
	overlay.state = state
	if phase!=0: return
	launch = -1.
	var url = state.controller_url
	pin.text = "PIN  "+state.pin
	address.text = url.trim_prefix("http://").trim_suffix("/") if url else tr("Ustaw CONTROLLER_IP")
	var link = url+"?pin="+state.pin+"&lang="+options.language if url else ""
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
	qr.get_parent().visible = true
	status.text = tr("Minimum 2 graczy   •   Potwierdź gotowość na telefonie")
	crew.clear()
	for p in state.players: crew[int(p.id)] = p
	refresh(int(state.match.host),int(state.match.total))

func disconnected():
	overlay.lost = true
	status.text = tr("Łączenie z serwerem…")
	qr.get_parent().visible = false
	crew.clear()
	refresh()

func _process(dt):
	t += dt
	if demo:
		if rehearsal.state: rehearsal.advance(dt,selected)
		overlay.state = rehearsal.state
		phase = rehearsal.state.phase if rehearsal.state else 0
		overlay.selected = selected
		if phase==0: launch = -1.
	sound.update(overlay.state if phase else null,dt)
	var elapsed = (t-launch)*3. if launch>=0 else 0.
	var in_space = phase!=0 and (launch<0 or elapsed>=2.16)
	var arena = null
	if in_space and overlay.showing_arena():
		arena = {0:coins,1:pong,2:potato,4:platforms,5:sumo,6:rush,7:racers,8:battle,9:trails,10:tower,11:course,12:pixel,13:frost,14:chase,15:climb,17:rocket,18:shop,19:rescue,20:alien,16:skyline}[int(overlay.state.last_game)]
		if arena==pong and overlay.multi_pong(): arena = polygon
	if in_space and overlay.showing_podium(): arena = podium
	for board in [coins,pong,polygon,potato,platforms,sumo,rush,racers,battle,trails,tower,course,pixel,frost,chase,climb,rocket,shop,rescue,alien,skyline,podium]:
		if board.visible and board!=arena: board.leave()
		board.visible = board==arena
	orbit.visible = in_space and not arena
	var view = arena.lens if arena else (orbit.lens if in_space else camera)
	if not view.current: view.current = true
	if in_space != overlay.visible:
		overlay.visible = in_space
		hud.visible = not in_space
	if in_space:
		if arena:
			if arena==coins:
				for astronaut in coins.crew: astronaut.show_rewards = not overlay.state.get("practice",false)
			arena.play(overlay.state,dt,t)
		else: orbit.move(t,overlay.state)
		overlay.update_preview()
		overlay.queue_redraw()
	else:
		for pad in pads: pad.animate(dt,t)
		fly(t,smoothstep(0.,2.15,elapsed))
	if shots and demo and sample==3: camera.fov = 21
	flash.color.a = smoothstep(1.95,2.15,elapsed)*(1-smoothstep(2.47,3.,elapsed))
	if shots: capture()

func capture():
	frames += 1
	var now = Time.get_ticks_msec()
	if now-start_ms<3000 or t<(sample+1)*2.8: return
	print("sample ",sample," fps ",frames*1000./(now-start_ms)," players ",overlay.state.players.size() if phase else crew.size()," phase ",phase)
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
