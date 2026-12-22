extends Node2D

const Map = preload("res://orbit.gd")
const Tiles = preload("res://falling_floor.gd")
const Pad = preload("res://pad.gd")
const ICE = Color("86efff")
const GOLD = Color("ffcb60")
const MUTED = Color("b6c4ee")
const INK = Color("080f2b")
const LINE = Color("52669e")
var font = FontVariation.new()
var heavy = FontVariation.new()
var state
var selected = -1
var lost = false
var clock = 0.

func setup(base):
	for f in [font,heavy]:
		f.base_font = base
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"):900 if f==heavy else 660}
	heavy.variation_transform = Transform2D(Vector2.RIGHT,Vector2(-.15,1),Vector2.ZERO)

func text(value,x,y,size,color=Color.WHITE,width=1500,bold=false):
	var f = heavy if bold else font
	var s = str(value)
	var extent = f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if extent>width: size = int(size*width/extent)
	var pos = Vector2(x-width*.5,y+size*.34)
	draw_string(f,pos+Vector2(0,3),s,HORIZONTAL_ALIGNMENT_CENTER,width,size,Color("060b2077"))
	draw_string(f,pos,s,HORIZONTAL_ALIGNMENT_CENTER,width,size,color)

func card(x,y,w,h,edge=LINE,fill=Color("090f30ef"),radius=22):
	var style = StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.border_color = edge
	style.set_border_width_all(2)
	draw_style_box(style,Rect2(x,y,w,h))

func player_color(p):
	return Color(Pad.COLORS[p.color]).lightened(.2)

func showing_arena():
	return ((state.phase==2 or state.phase==5 or state.phase==8) and state.countdown_ticks<=0) or (
		state.phase==4 and (state.last_game==0 or state.last_game==2 or state.last_game==4) and state.result_ticks<100)

func _draw():
	if not state: return
	var phase = int(state.phase)
	if showing_arena(): arena_hud()
	elif phase == 1: vote()
	elif phase in Map.PHASE_MODE:
		if state.countdown_ticks>0: countdown()
		else: arena()
	else: summary()
	if lost:
		draw_rect(Rect2(0,0,1600,900),Color("050820cf"))
		text("Przywracanie połączenia…",800,450,54,ICE)

func header(title,timer):
	card(46,45,272,74)
	text("RUNDA   %d / %d"%[state.match.round,state.match.total],182,81,31,ICE)
	text(title,800,78,62,Color.WHITE,920,true)
	card(1282,45,272,74)
	text(timer,1418,81,35,GOLD,250,true)

func vote():
	header("WYBIERZ PLANETĘ","%d s"%state.vote_left)
	var left = clampf(state.vote_left/10.,0.,1.)
	draw_line(Vector2(50,149),Vector2(1550,149),LINE,6)
	draw_line(Vector2(50,149),Vector2(50+1500*left,149),ICE if left>.3 else Color.CORAL,6)
	for i in 5:
		var mode = Map.ORDER[i]
		var accent = Color(Map.COLORS[mode])
		var x = 180+310*i
		var n = state.votes.count(mode)
		card(x-142,539,284,117,accent if n else LINE)
		draw_circle(Vector2(x,539),28,accent,true,-1,true)
		text("ABCDE"[mode],x,538,32,INK)
		text(Map.NAMES[mode],x,590,34,Color.WHITE,264,true)
		for j in 4:
			var dot = Vector2(x+21*(j-1.5),632)
			draw_circle(dot,6,accent if j<n else LINE,true,-1,true)
		if n:
			draw_circle(Vector2(x+94,275),30,INK,true,-1,true)
			draw_arc(Vector2(x+94,275),29,0,TAU,48,accent,3,true)
			text(n,x+94,274,31,accent)
	var count = state.players.size()
	for i in count:
		var p = state.players[i]
		var x = 800+(i-(count-1)*.5)*374
		var choice = int(state.votes[int(p.id)])
		card(x-177,705,354,100,GOLD if selected==int(p.id) else LINE)
		text(p.name,x,735,30,player_color(p),325)
		if choice>=0:
			text("ABCDE"[choice]+"   •   "+Map.NAMES[choice],x,776,24,Color(Map.COLORS[choice]))
		else: text("Wybiera…",x,776,24,MUTED)
	var hint = "Wybierz grę na telefonie. Możesz zmienić głos do końca odliczania."
	if selected>=0: hint = "DEMO     1–4   gracz      A–E   głos      Spacja   wynik      Esc   lobby"
	text(hint,800,851,26,ICE)

func countdown():
	var mode = int(state.last_game)
	var color = Color(Map.COLORS[mode])
	header(Map.NAMES[mode].to_upper(),"START")
	var number = ceili(state.countdown_ticks/60.)
	var pulse = (int(state.countdown_ticks-1)%60+1)/60.
	draw_circle(Vector2(800,431),117,Color("070c28c9"),true,-1,true)
	draw_arc(Vector2(800,431),117,-PI/2,-PI/2+TAU*pulse,96,color,9,true)
	text(number,800,420,145,Color.WHITE,420,true)
	card(180,706,1240,121,color)
	text(Map.RULES[mode],800,765,39,Color.WHITE,1180)

func arena_hud():
	var ended = state.phase==4
	var bomb = state.last_game==2
	var seconds = state.bomb.time_left if bomb else state.time_left
	var tiles = state.last_game==4
	var timer = "%d s"%seconds
	var fill = clampf(seconds/30.,0.,1.)
	if tiles:
		var remaining = Tiles.until_drop(state.floor.ticks)
		var count = state.floor.tiles.count("s")+state.floor.tiles.count("w")
		timer = "POLA   %d / 48"%count
		fill = remaining/float(Tiles.WARNING) if state.floor.tiles.contains("w") else 1.
	header("KONIEC RUNDY" if ended else Map.NAMES[int(state.last_game)].to_upper(),timer)
	draw_line(Vector2(312,108),Vector2(1288,108),LINE,5)
	draw_line(Vector2(312,108),Vector2(312+976*fill,108),Color.CORAL if fill<=.17 or (tiles and fill<1.) else GOLD,5)
	for p in state.players:
		var id = int(p.id)
		var x = 119 if id%2==0 else 1481
		var y = 225+int(id/2)*243
		var accent = player_color(p)
		var danger = bomb and p.id==state.bomb.holder
		if tiles: danger = alive(p) and state.floor.tiles[Tiles.index_at(p.x,p.y)]=="w"
		card(x-103,y,206,194,accent,Color("60182e") if danger else Color("090f30ef"))
		draw_circle(Vector2(x,y),24,accent,true,-1,true)
		text(id+1,x,y,27,INK)
		text(p.name,x,y+48,30,accent,188)
		if tiles:
			var status = "UCIEKAJ!" if danger else "W GRZE"
			if not alive(p): status = "ODPADA"
			if ended and p.name in state.result.winners: status = "+1 PKT"
			text(status,x,y+104,30,GOLD if danger else ICE,180,true)
		elif bomb:
			var action = "PRZEKAŻ!" if danger else "UCIEKAJ"
			if ended: action = "ODPADA" if danger else "+1 PKT"
			text(action,x,y+104,31,GOLD if danger else ICE,180,true)
		else: text(int(p.score),x,y+104,60,GOLD,182,true)
		for row in state.match.standings:
			if row.id==p.id: text("Mecz   •   %d pkt"%row.points,x,y+162,21,MUTED)
	var hint = Map.RULES[int(state.last_game)] if selected<0 else "DEMO   •   Strzałki przejmują sterowanie graczem %d   •   Esc   lobby"%(selected+1)
	if tiles and state.floor.tiles.contains("w"):
		hint = "Zejdź z pękających pól!   •   %.1f s"%(Tiles.until_drop(state.floor.ticks)/60.)
	if ended:
		hint = ("Remis   •   " if state.result.winners.size()>1 else "Wygrywa   •   ")+", ".join(state.result.winners)
		if bomb: hint = "Wybuch!   •   Odpada %s"%state.result.eliminated
	text(hint,800,866,32 if ended else 26,GOLD if ended else ICE,1440)

func arena():
	var mode = int(state.last_game)
	var timer = "%d   :   %d"%[state.pong.s0,state.pong.s1]
	header(Map.NAMES[mode].to_upper(),timer)
	card(388,158,824,624,Color(Map.COLORS[mode]))
	draw_set_transform(Vector2(400,170))
	draw_rect(Rect2(0,0,800,600),Color("101c40"))
	for i in 9: draw_line(Vector2(i*100,0),Vector2(i*100,600),Color("20315a"),2)
	for i in 7: draw_line(Vector2(0,i*100),Vector2(800,i*100),Color("20315a"),2)
	draw_dashed_line(Vector2(400,0),Vector2(400,600),MUTED,3,14)
	draw_rect(Rect2(14,state.pong.py0-44,14,88),ICE)
	draw_rect(Rect2(772,state.pong.py1-44,14,88),Color.CORAL)
	draw_circle(Vector2(state.pong.bx,state.pong.by),10,Color.WHITE,true,-1,true)
	draw_set_transform(Vector2.ZERO)
	for p in state.players:
		var id = int(p.id)
		var side = int(p.team)
		var x = 198 if side==0 else 1402
		var order = 0
		for other in state.players:
			if other.id<p.id and other.team==p.team: order+=1
		var y = 230+order*186
		var detail = "Niebiescy" if side==0 else "Czerwoni"
		card(x-160,y,320,158,player_color(p))
		text("%d   %s"%[id+1,p.name],x,y+34,30,player_color(p),288)
		text(detail,x,y+81,32,Color.WHITE,290,true)
		for row in state.match.standings:
			if row.id==p.id: text("Mecz   •   %d pkt"%row.points,x,y+128,23,MUTED)
	text(Map.RULES[mode],800,839,30,ICE)

func alive(p):
	return bool(int(state.floor.alive)&(1<<int(p.id)))

func summary():
	var m = state.match
	var title = "WYNIKI RUNDY"
	var hint = "Kolejny ekran za %d s"%state.result_seconds
	if state.phase==6:
		title = "WYNIKI MECZU"
		hint = "Gospodarz może wybrać rewanż lub lobby." if m.lobby_ready else "Za chwilę będzie można wybrać rewanż."
	if state.phase==7:
		title = "CZEKAMY NA ZAŁOGĘ"
		hint = "Wróć na telefonie do otwartej karty kontrolera. Pozostało %d s."%m.wait_left
	var badge = "KLASYFIKACJA"
	if state.phase==7: badge = "%d s"%m.wait_left
	if state.phase==4: badge = Map.NAMES[int(state.last_game)]
	header(title,badge)
	for i in m.standings.size():
		var p = m.standings[i]
		var y = 199+i*132
		card(290,y,1020,108,player_color(p))
		text(int(p.rank),355,y+52,46,GOLD)
		text(p.name,665,y+52,37,player_color(p),470)
		if not p.active: text("Offline",1000,y+52,28,MUTED)
		elif p.gained: text("+1",1000,y+52,35,ICE)
		text("%d pkt"%p.points,1195,y+52,36)
	text(hint,800,808,30,ICE)
