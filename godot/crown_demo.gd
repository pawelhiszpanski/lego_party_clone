extends RefCounted

var action = false
var human = -1
var ticks = 0

func start(state):
	state.time_left = 60
	state.crown = {"owner":-1,"shield":0,"chasers":[]}
	for i in 4:
		state.crown.chasers.append({"dash":0,"cool":0,"air":0,"gate":0,"dir":Vector2.ZERO})

func pos(p):
	return Vector2(p.x,p.y)

func advance(state,u,selected):
	var stick = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if stick or action: human = selected
	while ticks<int(u*60):
		ticks += 1
		step(state,stick)
		action = false
		if ticks==3600 and not state.practice: return true
	return false

func step(state,stick):
	var c = state.crown
	state.time_left = maxi(0,60-int(ticks/60))
	if c.shield: c.shield -= 1
	var target = Vector2(400,300)
	for p in state.players:
		if p.id==c.owner: target = pos(p)
	for p in state.players:
		var s = c.chasers[p.id]
		var at = pos(p)
		for key in ["cool","gate"]: s[key] = maxi(0,s[key]-1)
		var aim = (target-at).normalized()
		var move = aim
		if c.owner>=0 and c.shield>10:
			move = (target+Vector2.from_angle(p.id*TAU/4+ticks*.015)*160-at).normalized()
		var charge = c.owner>=0 and p.id!=c.owner and not c.shield and target.distance_to(at)<125
		if p.id==c.owner:
			move = (Vector2(400+270*cos(ticks*.023),300+170*sin(ticks*.035))-at).normalized()
		if p.id==human:
			move = stick
			charge = action
		if charge and not s.cool and not s.air:
			s.dir = move.normalized() if move else aim
			s.cool = 120
			s.dash = 11
		if s.air:
			at += s.dir*8.
			s.air -= 1
		elif s.dash: at += s.dir*13.
		else: at += move*(4.1 if p.id==c.owner else 4.7)
		if not s.air:
			for x in [245,555]:
				for y in [175,425]:
					var delta = at-Vector2(x,y)
					if delta.length()<63: at += delta.normalized()*(63-delta.length())
			if not s.gate and Vector2(absf(at.x-400)-323,at.y-300).length()<34:
				at = Vector2(680 if at.x<400 else 120,300)
				s.gate = 50
			if Vector2(at.x-400,absf(at.y-300)-210).length()<33:
				s.dir = Vector2.DOWN if at.y<300 else Vector2.UP
				s.air = 38
				s.dash = 0
		p.x = clampf(at.x,23,777)
		p.y = clampf(at.y,23,577)
		if p.id==c.owner: target = pos(p)
	for p in state.players:
		var s = c.chasers[p.id]
		if not c.shield and not s.air and p.id!=c.owner and (c.owner<0 or (s.dash and not c.chasers[c.owner].air)):
			if pos(p).distance_to(target)<(40 if c.owner<0 else 48):
				c.owner = p.id
				c.shield = 90
				s.dash = 0
		if s.dash: s.dash -= 1
		if c.owner==p.id and not state.practice: p.score += 1
