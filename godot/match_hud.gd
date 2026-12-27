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
var court
var podium
var preview = ColorRect.new()
var expand = 0.

func showing_podium():
	return state.phase==6 and state.match.completed>0 and not state.match.standings.is_empty()

func setup(base):
	preview.size = Vector2(1600,900)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.material = ShaderMaterial.new()
	preview.material.shader = preload("res://practice.gdshader")
	preview.show_behind_parent = true
	preview.visible = false
	add_child(preview)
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
	return (int(state.phase) in Map.PHASE_MODE and state.get("flight_ticks",0)<=Map.REVEAL_TICKS) or (
		state.phase==4 and int(state.last_game) in Map.POOL and state.result_ticks<100)

func update_preview():
	preview.visible = visible and state and showing_arena() and (state.get("practice",false) or state.get("expand_ticks",0)>0)
	if preview.visible:
		expand = smoothstep(0.,1.,1.-state.get("expand_ticks",36)/36.) if not state.get("practice",false) else 0.
		preview.material.set_shader_parameter("expand",expand)

func helmet(p,center):
	var tint = Color(Pad.COLORS[p.color])
	draw_circle(center,54,tint.darkened(.48),true,-1,true)
	draw_circle(center-Vector2(0,4),51,tint,true,-1,true)
	draw_arc(center-Vector2(0,4),46,3.55,5.1,32,tint.lightened(.5),5,true)
	card(center.x-45,center.y-28,90,64,Color("d4f4ff"),INK,30)
	for side in [-1,1]:
		var eye = center+Vector2(18*side,-1)
		var axis = Vector2(5,0) if side==1 and p.face=="wink" else Vector2(0,6)
		draw_line(eye-axis,eye+axis,ICE,6,true)
	if p.face=="surprised": draw_circle(center+Vector2(0,17),5,ICE)
	else: draw_arc(center+Vector2(0,9),10,.52,PI-.52,20,ICE,3,true)
	if p.ready:
		var dot = center+Vector2(39,-38)
		draw_circle(dot,21,INK,true,-1,true)
		draw_circle(dot,18,Color("65ffae"),true,-1,true)
		draw_polyline(PackedVector2Array([dot+Vector2(-9,0),dot+Vector2(-2,7),dot+Vector2(10,-7)]),INK,5,true)

func practice_hud():
	var mode = int(state.last_game)
	var accent = Color(Map.COLORS[mode])
	var count = state.players.size()
	var ready = state.players.filter(func(p): return p.ready).size()
	draw_set_transform(Vector2(-330*expand,0))
	card(22,22,280,856,LINE,Color("0c1535"))
	text(tr("GOTOWI")+"   %d / %d"%[ready,count],162,68,28,ICE,250,true)
	for i in count:
		var p = state.players[i]
		var y = 105+(i+.5)*732/count
		card(37,y-88,250,176,Color("59edab") if p.ready else LINE,Color("152347"))
		helmet(p,Vector2(162,y-16))
		text(p.name,162,y+58,26,player_color(p),220,true)
	draw_set_transform(Vector2(0,-176*expand))
	card(328,22,1248,132,LINE,Color("0c1535"))
	text(tr("TRENING")+"    /    "+Map.NAMES[mode].to_upper(),952,63,38,accent,1150,true)
	var rule = tr(Map.RULES[mode])
	if mode==0: rule = tr("Poruszaj się joystickiem i zbieraj monety. Wygrywa gracz z największą liczbą monet.")
	if mode==6: rule = tr("Zamaluj jak najwięcej pól swoim kolorem. Przejmuj też pola rywali!")
	if mode==8: rule = tr("Przytrzymaj STRZAŁ i chowaj się za osłonami. Zdobądź najwięcej eliminacji!")
	if mode==1 and multi_pong(): rule = tr("Chroń swój bok. Masz 3 życia. Wygrywa ostatni gracz.")
	if selected>=0: text(tr("R • Gotowość"),162,849,18,MUTED,220)
	text(rule,952,114,28,Color.WHITE,1180)
	draw_set_transform(Vector2.ZERO)

func _draw():
	if not state: return
	var phase = int(state.phase)
	if preview.visible:
		practice_hud()
		if state.get("flight_ticks",0)>0: flight()
	elif phase in Map.PHASE_MODE and state.get("flight_ticks",0)>0: flight()
	elif phase in Map.PHASE_MODE and state.countdown_ticks>0: countdown()
	elif showing_arena(): arena_hud()
	elif showing_podium(): ceremony()
	elif phase == 1: vote()
	else: summary()
	if lost:
		draw_rect(Rect2(0,0,1600,900),Color("050820cf"))
		text(tr("Przywracanie połączenia…"),800,450,54,ICE)

func header(title,timer):
	card(46,45,272,74)
	text(tr("RUNDA   %d / %d")%[state.match.round,state.match.total],182,81,31,ICE)
	text(title,800,78,62,Color.WHITE,920,true)
	card(1282,45,272,74)
	text(timer,1418,81,35,GOLD,250,true)

func vote():
	header(tr("WYBIERZ PLANETĘ"),"%d s"%state.vote_left)
	var left = clampf(state.vote_left/10.,0.,1.)
	draw_line(Vector2(50,149),Vector2(1550,149),LINE,6)
	draw_line(Vector2(50,149),Vector2(50+1500*left,149),ICE if left>.3 else Color.CORAL,6)
	for i in 4:
		var mode = state.choices[i]
		var accent = Color(Map.COLORS[mode])
		var x = 236+376*i
		var n = state.votes.count(i)
		card(x-142,539,284,117,accent if n else LINE)
		draw_circle(Vector2(x,539),28,accent,true,-1,true)
		text("ABCD"[i],x,538,32,INK)
		text(tr("Losowo") if mode==3 else Map.NAMES[mode],x,590,34,Color.WHITE,264,true)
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
			var mode = state.choices[choice]
			text("ABCD"[choice]+"   •   "+(tr("Losowo") if mode==3 else Map.NAMES[mode]),x,776,24,Color(Map.COLORS[mode]))
		else: text(tr("Wybiera…"),x,776,24,MUTED)
	var hint = tr("Wybierz grę na telefonie. Możesz zmienić głos do końca odliczania.")
	if selected>=0: hint = tr("DEMO     1–4   gracz      A–D   głos      Spacja   wynik      Esc   lobby")
	text(hint,800,851,26,ICE)

func flight():
	var progress = 1.-state.flight_ticks/float(Map.FLIGHT_TICKS)
	var center = Vector2(800,450)
	var intensity = smoothstep(.08,.72,progress)
	for i in range(84):
		var direction = Vector2.from_angle(i*2.39996)
		var distance = fposmod(i*.41421356+progress*progress*1.9,1.)
		var start = center+direction*(150.+distance*780.)
		draw_line(start,start+direction*(35.+190.*distance)*intensity,
			Color(1,1,1,intensity*distance),1.+distance*3.,true)
	# Switch cameras inside the fully opaque part of the flash.
	var flash = smoothstep(.56,.77,progress)*(1.-smoothstep(.82,1.,progress))
	draw_rect(Rect2(0,0,1600,900),Color(1,1,1,flash))

func countdown():
	var mode = int(state.last_game)
	var color = Color(Map.COLORS[mode])
	header(Map.NAMES[mode].to_upper(),"START")
	var number = ceili(state.countdown_ticks/60.)
	var pulse = (int(state.countdown_ticks-1)%60+1)/60.
	draw_circle(Vector2(800,431),84,Color("070c2899"),true,-1,true)
	draw_arc(Vector2(800,431),84,-PI/2,-PI/2+TAU*pulse,96,color,9,true)
	text(number,800,424,104,Color.WHITE,420,true)
	card(120,816,1360,76,color)
	var rule = tr(Map.RULES[mode])
	if mode==1 and multi_pong(): rule = tr("Chroń swój bok. Masz 3 życia. Wygrywa ostatni gracz.")
	text(rule,800,853,30,Color.WHITE,1300)

func race_hud():
	var r = state.race
	header("MOON CIRCUIT","%02d:%05.2f"%[int(r.ticks/3600),fmod(r.ticks/60.,60.)])
	for p in state.players:
		var c = r.cars[int(p.id)]
		var x = 119 if int(p.id)%2==0 else 1481
		var y = 207+int(p.id/2)*260
		var accent = player_color(p)
		card(x-101,y,202,199,accent)
		text(p.name,x,y+34,28,accent,180)
		text("P%d"%c.rank,x,y+91,54,GOLD if c.rank==1 else Color.WHITE,180,true)
		var item = ["","Rakieta","Mina","Olej","Tarcza","Nitro"][int(c.item)]
		if c.item or c.shield or c.spin or c.slip:
			var status = tr(item) if c.item else tr("Tarcza")
			if c.spin or c.slip: status = tr("Poślizg!")
			text(status,x,y+225,24,GOLD,185,true)
		text(tr("OKR. %d/3")%c.lap,x,y+146,25,ICE)
		draw_rect(Rect2(x-78,y+170,156,9),LINE)
		draw_rect(Rect2(x-78,y+170,156*(minf(1.,c.boost/45.) if c.boost else minf(c.charge/15.,1.)),9),ICE if c.boost else GOLD)
	var hint = tr("Strzałki • skręt     Spacja • drift     E • przedmiot") if selected>=0 else tr("Niebieskie strzałki • turbo     Skrzynki • losowy przedmiot")
	if state.phase==4: hint = tr("Wygrywa   •   ")+", ".join(state.result.winners)
	text(hint,800,860,29,ICE)

func trail_hud():
	var race = state.trails
	header("LIGHT TRAILS","%.1f×"%(10./race.period))
	for p in state.players:
		var id = int(p.id)
		var rider = race.riders[id]
		var x = 119 if id%2==0 else 1481
		var y = 232+int(id/2)*245
		var accent = player_color(p)
		card(x-101,y,202,160,accent if rider.alive else LINE)
		text(p.name,x,y+41,30,accent,184)
		if rider.alive:
			var dir = Vector2.from_angle(PI*.5*rider.dir)
			var pos = Vector2(x,y+105)
			draw_line(pos-dir*24,pos+dir*24,accent,7,true)
			for side in [-1,1]: draw_line(pos+dir*24,pos+dir*4+dir.orthogonal()*side*20,accent,7,true)
		else: text(tr("ODPADA"),x,y+105,25,MUTED)
	var hint = tr("Strzałki • skręcaj względem motocykla") if selected>=0 else tr(Map.RULES[9])
	if state.phase==4:
		hint = (tr("Remis   •   ") if state.result.winners.size()>1 else tr("Wygrywa   •   "))+", ".join(state.result.winners)
	text(hint,800,863,28,ICE)

func arena_hud():
	if state.last_game==17:
		header("ROCKET RUSH",str(state.time_left)+" s")
		for i in state.players.size():
			var p = state.players[i]
			var x = 800+(i-(state.players.size()-1)*.5)*336
			var out = state.rocket.pilots[int(p.id)].dead
			text(p.name+"   "+(tr("ODPADA") if out else str(int(p.y/30))+"%"),x,810,25,MUTED if out else player_color(p),320)
		var tip = tr(Map.RULES[17])
		if state.phase==4: tip = tr("Wygrywa   •   ")+", ".join(state.result.winners)
		card(60,836,1480,51)
		text(tip,800,863,26,ICE,1480)
		return
	if state.last_game==18:
		header("SHOPPING CHAOS",str(state.time_left)+" s")
		var data = state.shop
		var names = ["KRYSZTAŁ","PLANETA","BATERIA","UFO"]
		var colors = ["51eeff","ffb833","78ff84","ff75db"]
		for p in state.players:
			var buyer = data.buyers[int(p.id)]
			var c = int(buyer.corner)
			var x = 132 if c%2==0 else 1468
			var y = 154 if c<2 else 550
			card(x-115,y,230,212,player_color(p))
			text(p.name,x,y+34,28,player_color(p),208)
			text(str(p.score),x,y+79,37,Color.WHITE)
			text(tr("ZAMÓWIENIE"),x,y+128,18,MUTED)
			text(tr(names[int(buyer.order)]),x,y+170,26,Color(colors[int(buyer.order)]),205,true)
			if buyer.cool: text("+3" if buyer.hit>0 else "−2",x,y+240,28,Color("79ff92") if buyer.hit>0 else Color("ff6175"),82)
		var tip = tr(Map.RULES[18])
		if state.phase==4: tip = tr("Wygrywa   •   ")+", ".join(state.result.winners)
		card(60,836,1480,51)
		text(tip,800,863,26,ICE,1480)
		return
	if state.last_game==19:
		header("LUNAR RESCUE",str(state.time_left)+" s")
		for i in state.players.size():
			var p = state.players[i]
			var x = 800+(i-(state.players.size()-1)*.5)*336
			card(x-151,738,302,78,player_color(p))
			text(p.name,x-35,778,26,player_color(p),194)
			text(str(p.score),x+103,778,35,Color.WHITE,80,true)
			var progress = state.rescue.ships[int(p.id)].hold
			if progress: draw_rect(Rect2(x-134,800,268*progress/60.,6),player_color(p))
		var tip = tr(Map.RULES[19])
		if state.phase==4: tip = tr("Wygrywa   •   ")+", ".join(state.result.winners)
		card(60,836,1480,51)
		text(tip,800,863,26,ICE,1480)
		return
	if state.last_game==20:
		header("ALIEN ABDUCTION",str(state.time_left)+" s")
		for i in state.players.size():
			var p = state.players[i]
			var x = 119 if i%2==0 else 1481
			var y = 206+int(i/2)*300
			var ufo = state.alien.craft[int(p.id)]
			card(x-105,y,210,165,player_color(p))
			text(p.name,x,y+34,28,player_color(p),190)
			text(str(p.score),x,y+88,42,Color.WHITE,180,true)
			text("+"+str(ufo.bonus) if ufo.flash else ("✦" if ufo.stun else ""),x,y+132,28,GOLD)
			if ufo.progress: draw_rect(Rect2(x-88,y+143,1.76*ufo.progress,6),player_color(p))
		card(335,774,930,53)
		text(tr("Kura  +1     Owca  +2     Krowa  +3     Złota krowa  +7"),800,798,27,GOLD)
		var tip = tr(Map.RULES[20])
		if state.phase==4: tip = tr("Wygrywa   •   ")+", ".join(state.result.winners)
		card(60,836,1480,51)
		text(tip,800,863,26,ICE,1480)
		return
	if state.last_game==16:
		header("SKY STACK",str(state.time_left)+" s")
		for i in state.players.size():
			var p = state.players[i]
			var s = state.stack[int(p.id)]
			var x = 800+(i-(state.players.size()-1)*.5)*390
			var accent = player_color(p)
			card(x-151,710,302,100,accent)
			text(p.name,x,739,28,accent,280)
			text(str(s.height),x,782,39,Color.WHITE,280,true)
			if s.cool and s.hit!=1:
				text(tr("IDEALNIE!" if s.hit==2 else "PUDŁO"),x,162,28,GOLD if s.hit==2 else Color("ff7088"),320)
		var tip = tr(Map.RULES[16]) if selected<0 else tr("Spacja • połóż piętro")
		if state.phase==4: tip = tr("Wygrywa   •   ")+", ".join(state.result.winners)
		card(60,836,1480,51)
		text(tip,800,863,26,ICE,1480)
		return
	if state.last_game==15:
		header("LAVA CLIMB","×%.1f"%(1.+.0011*state.lava.ticks/.65))
		var tip = tr(Map.RULES[15]) if selected<0 else tr("Lewo / prawo • ruch     Spacja • skok")
		if state.phase==4: tip = tr("Wygrywa   •   ")+", ".join(state.result.winners)
		card(60,836,1480,51)
		text(tip,800,863,26,ICE,1480)
		return
	if state.last_game==12:
		header("PIXEL PULSE",tr("3 WZORY"))
		var hint = tr("Strzałki • ruch     Spacja • maluj lub wymaż") if selected>=0 else tr(Map.RULES[12])
		if state.phase==4: hint = tr("Wygrywa   •   ")+", ".join(state.result.winners)
		text(hint,800,863,26,ICE,1480)
		return
	if state.last_game==9:
		trail_hud()
		return
	if state.last_game==7:
		race_hud()
		return
	if state.last_game==1:
		pong_hud()
		return
	var ended = state.phase==4
	var bomb = state.last_game==2
	var seconds = state.time_left
	var tiles = state.last_game==4
	var timer = "%d s"%seconds
	if state.last_game==13: timer = tr("ŚLIZG %d/3")%state.ice.turn
	var rush = state.last_game==6
	var battle = state.last_game==8
	var fill = clampf(seconds/(60. if battle or state.last_game in [10,14] else (45. if rush or state.last_game==11 else 30.)),0.,1.)
	var sumo = state.last_game==5
	if sumo:
		fill = state.sumo.radius/275.
		timer = "%d s"%state.time_left
	if bomb:
		timer = "—"
		for p in state.players:
			if p.id==state.bomb.holder: timer = p.name
	elif tiles:
		var remaining = Tiles.until_drop(state.floor.ticks)
		var count = state.floor.tiles.count("s")+state.floor.tiles.count("w")
		timer = tr("POLA   %d / 48")%count
		fill = remaining/float(Tiles.WARNING) if state.floor.tiles.contains("w") else 1.
	header(tr("KONIEC RUNDY") if ended else Map.NAMES[int(state.last_game)].to_upper(),timer)
	if not bomb and state.last_game!=13:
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
		if state.last_game==14:
			var owner = state.crown.owner==id
			text("%.1f s"%(p.score/60.),x,y+94,39,GOLD,180,true)
			text(tr("KORONA") if owner else tr("GOŃ"),x,y+131,21,GOLD if owner else ICE,180)
		elif state.last_game==13:
			var skater = state.ice.skaters[id]
			text(int(p.score),x,y+94,40,GOLD,180,true)
			var status = ("+"+str(int(skater.award))) if state.ice.mode==2 else ("OK  " if skater.locked else "")+str(int(skater.power))+"%"
			text(status,x,y+131,21,ICE,180)
		elif state.last_game==11:
			var r = state.run.runners[id]
			text("%d%%"%int(p.score/23.),x,y+97,43,GOLD,180,true)
			draw_rect(Rect2(x-81,y+129,162,9),LINE)
			draw_rect(Rect2(x-81,y+129,162*p.score/2300.,9),ICE if r.boost else accent)
		elif state.last_game==10:
			var b = state.tower.builders[id]
			text(int(p.score),x,y+97,49,GOLD,182,true)
			var status = tr("WRACAJ") if b.carry else ("DASH" if not b.cooldown else "%.1f s"%(b.cooldown/60.))
			if b.carry==6: status = tr("Rakieta")
			if b.carry==5: status += " ×3"
			text(status,x,y+135,19,GOLD if b.carry else ICE,180)
		elif battle:
			var gun = state.battle.guns[id]
			text("%d KO"%p.score,x,y+96,36,GOLD,180,true)
			for j in 4:
				draw_rect(Rect2(x-76+39*j,y+126,35,12),accent if gun.hp>j else LINE)
			if gun.out:
				text("%.1f s"%(gun.out/60.),x,y+164,23,ICE)
				continue
		elif sumo:
			var f = state.sumo.fighters[id]
			for life in 3:
				draw_circle(Vector2(x+(life-1)*38,y+92),12,accent if life<f.lives else LINE,true,-1,true)
			var label = "DASH" if not f.cooldown else "%.1f s"%(f.cooldown/60.)
			text(label if f.lives else tr("ODPADA"),x,y+128,24,ICE if f.cooldown else GOLD)
		elif tiles:
			var status = tr("UCIEKAJ!") if danger else tr("W GRZE")
			if not alive(p): status = tr("ODPADA")
			if ended and p.name in state.result.winners: status = tr("+1 PKT")
			text(status,x,y+104,30,GOLD if danger else ICE,180,true)
		elif bomb:
			var action = tr("PRZEKAŻ!") if danger else tr("UCIEKAJ")
			if ended: action = tr("ODPADA") if danger else tr("+1 PKT")
			text(action,x,y+104,31,GOLD if danger else ICE,180,true)
		else: text(int(p.score),x,y+104,60,GOLD,182,true)
		if rush and state.rush.boost[id] and not ended:
			var boost = state.rush.boost[id]
			var label = tr("TURBO") if boost>0 else tr("PĘDZEL")
			text(label+" %.1f s"%(absf(boost)/60.),x,y+162,23,GOLD if boost>0 else Color("ff8ee2"),186)
			continue
		for row in state.match.standings:
			if row.id==p.id: text(tr("Mecz   •   %d pkt")%row.points,x,y+162,21,MUTED)
	var hint = tr(Map.RULES[int(state.last_game)]) if selected<0 else tr("DEMO   •   Strzałki przejmują sterowanie graczem %d   •   Esc   lobby")%(selected+1)
	if state.last_game==14 and selected>=0: hint = tr("Strzałki • ruch     Spacja • szarża")
	if state.last_game==13 and selected>=0: hint = tr("Strzałki • celowanie     Spacja • zablokuj kierunek i moc")
	if state.last_game==11 and selected>=0: hint = tr("Góra / dół • zmiana toru     Spacja • skok     Zielone strzałki • turbo")
	if state.last_game==10 and selected>=0: hint = tr("Strzałki • ruch     E • podnieś lub ukradnij     Spacja • szarża")
	if battle and selected>=0: hint = tr("Strzałki • ruch     Spacja • strzał     Shift • unik")
	if rush: hint = tr("Żółte strzałki • przyspieszenie      Różowy plus • szeroki pędzel")
	if sumo and selected>=0: hint = tr("Strzałki • ruch     Spacja • szarża")
	if tiles and state.floor.tiles.contains("w"):
		hint = tr("Zejdź z pękających pól!   •   %.1f s")%(Tiles.until_drop(state.floor.ticks)/60.)
	if ended:
		hint = (tr("Remis   •   ") if state.result.winners.size()>1 else tr("Wygrywa   •   "))+", ".join(state.result.winners)
		if bomb: hint = tr("Wybuch!   •   Odpada %s")%state.result.eliminated
	text(hint,800,866,32 if ended else 26,GOLD if ended else ICE,1440)

func multi_pong():
	return state.pong.get("sides",[]).size()>2

func polygon_hud():
	var pg = state.pong
	var sides = pg.sides
	var labels = [tr("LEWA"),tr("PRAWA"),tr("DÓŁ"),tr("GÓRA")]
	header("PONG",tr("TRÓJKĄT") if sides.size()==3 else tr("KWADRAT"))
	var hint = tr("Przesuwaj palec w pionie lub poziomie zgodnie ze wskazówką na telefonie.")
	for i in sides.size():
		var s = sides[i]
		var p = state.match.standings.filter(func(row): return row.id==s.id).front()
		var x = 186 if i%2==0 else 1414
		var y = 206 if i<2 else 506
		if i==3: y = 171
		if i==1 and sides.size()==4: y = 476
		var accent = player_color(p) if s.lives else MUTED
		card(x-134,y,268,202,accent)
		text(labels[i],x,y+34,25,accent,244,true)
		text(p.name,x,y+89,36,Color.WHITE,246,true)
		if s.lives:
			for j in 3:
				var pos = Vector2(x+52*(j-1),y+152)
				draw_circle(pos,17,accent if j<s.lives else LINE)
				draw_circle(pos,12,accent.lightened(.36) if j<s.lives else INK)
		else: text(tr("ODPADA"),x,y+149,28,MUTED)
		if selected==s.id: hint = tr("DEMO   •   %s   •   Strzałki %s")%[p.name,tr("góra / dół") if i<2 else tr("lewo / prawo")]
	if pg.win>=0: hint = tr("Wygrywa %s")%state.result.winners[0]
	text(hint,800,858,32,GOLD if pg.win>=0 else ICE,1450,true)

func pong_hud():
	if multi_pong():
		polygon_hud()
		return
	var pg = state.pong
	header("PONG",tr("DO 3 PKT"))
	for team in 2:
		var x = 145 if team==0 else 1455
		var accent = court.TEAMS[team]
		card(x-121,217,242,400,accent)
		text(tr("NIEBIESCY") if team==0 else tr("CZERWONI"),x,261,31,accent,215,true)
		var pulse = court.flash if team==court.last_team else 0.
		text(int(pg.s0 if team==0 else pg.s1),x,355,int(112+24*pulse),accent,205,true)
		var y = 461
		for p in state.players:
			if p.team!=team: continue
			text(p.name,x,y,27,player_color(p),211)
			for row in state.match.standings:
				if row.id==p.id: text(tr("%d pkt")%row.points,x,y+34,20,MUTED)
			y += 80
		if pulse>0 or pg.win==team:
			text(tr("WYGRANA!") if pg.win==team else tr("GOL!"),x,672,40,accent,230,true)
	var hint = tr("Przesuń palec lub dotknij miejsca, do którego ma dojechać paletka.")
	if selected>=0:
		for p in state.players:
			if p.id==selected:
				hint = tr("DEMO   •   Strzałki góra / dół   •   Twoja strona: ")+(tr("lewa") if p.team==0 else tr("prawa"))
	text(hint,800,860,26,ICE)

func alive(p):
	return bool(int(state.floor.alive)&(1<<int(p.id)))

func ceremony():
	var m = state.match
	var winners = m.standings.filter(func(p): return p.rank==1)
	var title = tr("FINAŁ")
	if podium.time>=2.83: title = tr("ZWYCIĘSTWO!") if winners.size()==1 else tr("WSPÓLNE ZWYCIĘSTWO!")
	text(title,800,65,68,GOLD,1240,true)
	for s in podium.stands:
		if podium.time<(3-s.rank)*1.04+.76: continue
		var p = m.standings.filter(func(row): return row.id==s.id).front()
		var x = 800+s.stage.position.x*90
		var y = 450+(3.5-s.stage.position.y)*89+s.diameter*6.3
		var accent = Color(podium.MEDALS[s.rank-1])
		var w = s.diameter*77
		draw_circle(Vector2(x,y+47),32,accent)
		text(s.rank,x,y+45,42,INK,60,true)
		text(p.name,x,y+107,40,Color.WHITE,w,true)
		text(tr("%d pkt")%p.points,x,y+150,30,accent,w)
	if podium.time>=3.:
		for p in m.standings:
			if p.rank>3:
				card(510,763,580,52)
				text(tr("4.   %s     %d pkt")%[p.name,p.points],800,788,28,player_color(p),540)
	var hint = tr("Rozegrane rundy  ·  %d")%m.completed
	if m.lobby_ready:
		if selected>=0: hint = tr("Spacja   rewanż       Esc   lobby")
		elif state.players.size()<2: hint = tr("Rewanż wymaga dwóch graczy")
		else: hint = tr("Gospodarz wybiera na telefonie    ·    Rewanż lub lobby")
		hint += tr("     ·     Lobby za %d s")%maxi(0,ceili(15.-m.podium_ticks/60.))
	card(220,830,1160,58)
	text(hint,800,858,27,ICE,1100)

func summary():
	var m = state.match
	var title = tr("WYNIKI RUNDY")
	var hint = tr("Kolejny ekran za %d s")%state.result_seconds
	if state.phase==6:
		title = tr("MECZ PRZERWANY")
		hint = tr("Gospodarz może wybrać rewanż lub lobby.") if m.lobby_ready else tr("Za chwilę będzie można wybrać rewanż.")
	if state.phase==7:
		title = tr("CZEKAMY NA ZAŁOGĘ")
		hint = tr("Wróć na telefonie do otwartej karty kontrolera. Pozostało %d s.")%m.wait_left
	var badge = tr("KLASYFIKACJA")
	if state.phase==7: badge = "%d s"%m.wait_left
	if state.phase==4: badge = Map.NAMES[int(state.last_game)]
	header(title,badge)
	if state.phase==6:
		text(tr("Nie ukończono żadnej rundy"),800,440,48)
		text(hint,800,808,30,ICE)
		return
	for i in m.standings.size():
		var p = m.standings[i]
		var y = 199+i*132
		card(290,y,1020,108,player_color(p))
		text(int(p.rank),355,y+52,46,GOLD)
		text(p.name,665,y+52,37,player_color(p),470)
		if not p.active: text("Offline",1000,y+52,28,MUTED)
		elif p.gained: text("+1",1000,y+52,35,ICE)
		text(tr("%d pkt")%p.points,1195,y+52,36)
	text(hint,800,808,30,ICE)
