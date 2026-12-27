extends RefCounted

var human = -1
var lock = false
var ticks = 0

func setup(state,turn):
	var values = range(11)+[5]
	values.shuffle()
	var data = {"turn":turn,"mode":0,"ticks":0,"hits":0,"zones":[],"skaters":[]}
	state.ice = data
	for k in 12:
		data.zones.append([randi_range(60,140)+200*(k%4),randi_range(60,140)+200*int(k/4),values[k]])
		if k%4==0: data.zones[k][0] = randi_range(145,174)
		if k%4==3: data.zones[k][0] = randi_range(626,655)
	for i in 4:
		data.skaters.append({"dx":.8 if i%2==0 else -.8,"dy":.6 if i<2 else -.6,"power":10,"locked":false,"award":0,"v":Vector2.ZERO})
	if turn!=1: return
	for p in state.players:
		p.x = 80+640*(p.id%2)
		p.y = 100+400*int(p.id/2)

func advance(state,u,selected):
	var stick = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if stick or lock: human = selected
	while ticks<int(u*60):
		ticks += 1
		if step(state,stick.normalized()): return true
		lock = false
	return false

func step(state,stick):
	var data = state.ice
	data.ticks += 1
	if data.mode==0:
		var waiting = false
		for p in state.players:
			var s = data.skaters[p.id]
			if s.locked: continue
			s.power = 100-abs(data.ticks%120-60)*90/60
			if human==p.id:
				if stick:
					s.dx = stick.x
					s.dy = stick.y
				s.locked = lock
			else:
				s.locked = data.ticks>=45+39*p.id
			if not s.locked: waiting = true
			s.v = Vector2(s.dx,s.dy)*(1+s.power*.19)
		if not waiting:
			data.mode = 1
			data.ticks = 0
		return false
	if data.mode==2:
		if data.ticks>=108:
			if data.turn==3: return true
			setup(state,data.turn+1)
		return false
	var moving = false
	for p in state.players:
		var s = data.skaters[p.id]
		p.x += s.v.x
		p.y += s.v.y
		if p.x<24 or p.x>776:
			s.v.x *= -.88
			data.hits += 1
		if p.y<24 or p.y>576:
			s.v.y *= -.88
			data.hits += 1
		p.x = clampf(p.x,24,776)
		p.y = clampf(p.y,24,576)
		s.v *= .982
		if s.v.length()>.24: moving = true
		else: s.v = Vector2.ZERO
	for p in state.players:
		for q in state.players:
			if p.id>=q.id: continue
			var delta = Vector2(q.x-p.x,q.y-p.y)
			if delta.length()>=48: continue
			var n = delta.normalized()
			var a = data.skaters[p.id]
			var b = data.skaters[q.id]
			var impulse = .97*(a.v-b.v).dot(n)
			if impulse>0:
				a.v -= impulse*n
				b.v += impulse*n
				data.hits += 1
	if not moving:
		for p in state.players:
			var s = data.skaters[p.id]
			var best = INF
			for zone in data.zones:
				var d = Vector2(p.x-zone[0],p.y-zone[1]).length()
				if d<best:
					best = d
					s.award = zone[2]
			if not state.practice: p.score += s.award
		data.mode = 2
		data.ticks = 0
	return false
