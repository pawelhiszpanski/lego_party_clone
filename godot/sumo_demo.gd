extends RefCounted

var clock = 0.
var queued = false
const CENTER = Vector2(400,300)

func start(state):
	state.sumo = {"radius":275.,"hits":0,"fighters":[{},{},{},{}]}
	for i in state.players.size():
		var p = state.players[i]
		var pos = CENTER+Vector2.from_angle(PI/4+TAU*i/state.players.size())*165
		state.sumo.fighters[p.id] = {"lives":3,"out":0,"shield":0,"cooldown":0,"dash":0,"v":Vector2.ZERO,"pos":pos}
		p.x = pos.x
		p.y = pos.y

func advance(state,dt,selected):
	queued = queued or Input.is_action_just_pressed("ui_accept")
	clock += dt*60.
	while state.phase==9 and clock>=1:
		clock -= 1
		step(state,selected)
		queued = false

var ticks = 0
func step(state,selected):
	ticks += 1
	state.time_left = ceili((4500-ticks)/60.)
	var s = state.sumo
	s.radius = maxf(62,275-maxi(0,ticks-300)*.065)
	var active = []
	for p in state.players:
		var f = s.fighters[p.id]
		if not f.lives:
			f.out = maxi(1,f.out-1)
			continue
		if f.out:
			f.out -= 1
			if not f.out:
				f.pos = CENTER+Vector2(24 if p.id%2 else -24,24 if p.id>=2 else -24)
				f.shield = 60
				p.x = f.pos.x
				p.y = f.pos.y
			continue
		active.append(f)
		f.cooldown = maxi(0,f.cooldown-1)
		f.shield = maxi(0,f.shield-1)
		var aim = Vector2.ZERO
		for q in state.players:
			var other = s.fighters[q.id]
			if q.id==p.id or not other.lives or other.out or other.shield: continue
			var delta = other.pos-f.pos
			if aim==Vector2.ZERO or delta.length()<aim.length(): aim = delta
		var dir = aim.normalized()
		var attack = aim.length()<148 and ticks>60+p.id*18 and (ticks+p.id*11)%37==0
		if f.pos.distance_to(CENTER)>s.radius*.72: dir = f.pos.direction_to(CENTER)
		if p.id==selected:
			dir = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
			attack = queued
		if attack and not f.cooldown:
			if dir==Vector2.ZERO: dir = aim.normalized()
			if dir!=Vector2.ZERO:
				f.dash = 11
				f.cooldown = 150
				f.shield = 0
				f.v = dir.normalized()*12
		if not f.dash: f.v = f.v.lerp(dir*3.6,.095 if f.v.length()>5 else .32)
		f.pos += f.v
	for i in active.size():
		var a = active[i]
		for b in active.slice(i+1):
			var d = a.pos.distance_to(b.pos)
			if a.shield or b.shield or d>=48: continue
			var normal = a.pos.direction_to(b.pos) if d>.001 else Vector2.RIGHT
			a.pos -= normal*(48-d)*.5
			b.pos += normal*(48-d)*.5
			var speed = (a.v-b.v).dot(normal)
			if speed<=0: continue
			var impulse = speed*.58
			if a.dash or b.dash:
				s.hits += 1
				impulse += 9
				a.dash = 0
				b.dash = 0
			a.v -= normal*impulse
			b.v += normal*impulse
	var survivors = []
	var fallen = []
	var best = 0
	for p in state.players:
		var f = s.fighters[p.id]
		if not f.lives: continue
		p.x = f.pos.x
		p.y = f.pos.y
		if f.dash:
			f.dash -= 1
			if not f.dash: f.v *= .25
		if not f.out and f.pos.distance_to(CENTER)>s.radius:
			f.lives -= 1
			f.out = 48
			f.cooldown = 0
			f.dash = 0
			f.v = Vector2.ZERO
			if not f.lives: fallen.append(p.name)
		if f.lives:
			best = maxi(best,f.lives)
			survivors.append(p)
	if survivors.size()>1 and ticks<4500: return
	var winners = fallen if survivors.is_empty() else []
	for p in survivors:
		if s.fighters[p.id].lives==best: winners.append(p.name)
	state.phase = 4
	state.result_ticks = 0
	state.result = {"winners":winners}
	for row in state.match.standings:
		row.gained = int(row.name in winners)
		row.points = row.gained
		row.rank = 1 if row.gained else winners.size()+1
	state.match.standings.sort_custom(func(a,b): return a.rank<b.rank)
