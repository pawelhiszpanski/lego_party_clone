extends RefCounted

var action = false
var human = -1
var ticks = 0

func animal(k):
	return {"x":400 if k==12 else 105+k%4*195+randi_range(-35,35),"y":300 if k==12 else 115+int(k/4)*180+randi_range(-35,35),"kind":3 if k==12 else k%3,"angle":randf()*TAU,"owner":-1,"wait":0}

func start(state):
	state.time_left = 60
	state.alien = {"animals":[],"craft":[]}
	for k in 13: state.alien.animals.append(animal(k))
	state.alien.animals[12].wait = 720
	for i in 4:
		state.alien.craft.append({"v":Vector2.ZERO,"beam":false,"stun":0,"target":-1,"lift":0,"progress":0,"bonus":0,"flash":0})
	for p in state.players:
		p.x = 80 if p.id%2==0 else 720
		p.y = 100 if p.id<2 else 500

func advance(state,u,selected):
	var stick = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if stick or action: human = selected
	while ticks<int(u*60):
		ticks += 1
		step(state,stick)
		action = false
		if not state.practice:
			state.time_left = 60-int(ticks/60)
			if ticks>=3600: return true
	return false

func drop(d,s):
	if s.target>=0: d.animals[s.target].owner = -1
	s.target = -1
	s.lift = 0
	s.progress = 0

func pos(p):
	return Vector2(p.x,p.y)

func step(state,stick):
	var d = state.alien
	for k in 13:
		var a = d.animals[k]
		if a.wait:
			a.wait -= 1
			if not a.wait: d.animals[k] = animal(k)
		elif a.owner<0:
			if (ticks+37*k)%95==0: a.angle += randf_range(-1.5,1.5)
			var to = pos(a)+Vector2.from_angle(a.angle)*(1.18 if not a.kind else .72)
			a.x = clampf(to.x,48,752)
			a.y = clampf(to.y,48,552)
			if to.x!=a.x: a.angle = PI-a.angle
			if to.y!=a.y: a.angle = -a.angle
	for p in state.players:
		var s = d.craft[p.id]
		var at = pos(p)
		var aim = stick
		s.flash = maxi(0,s.flash-1)
		s.beam = action or Input.is_key_pressed(KEY_SPACE)
		if p.id!=human:
			var best = INF
			aim = Vector2.ZERO
			for a in d.animals:
				if a.wait or a.owner>=0 and a.owner!=p.id: continue
				var dist = at.distance_to(pos(a))
				if dist<best:
					best = dist
					aim = at.direction_to(pos(a)) if dist>22 else Vector2.ZERO
			s.beam = best<57
		if s.stun:
			s.stun -= 1
			s.beam = false
			s.v *= .88
		else: s.v = s.v.lerp(aim*(2.3 if s.target>=0 else 5.7),.27)
		p.x += s.v.x
		p.y += s.v.y
		for q in state.players:
			if q.id>=p.id: continue
			var diff = pos(p)-pos(q)
			if diff.length()>=71: continue
			var axis = diff.normalized() if diff else Vector2.RIGHT
			var push = axis*(71-diff.length())*.5
			p.x += push.x
			p.y += push.y
			q.x -= push.x
			q.y -= push.y
			var other = d.craft[q.id]
			var speed = axis.dot(s.v-other.v)
			if speed<0 and not s.stun and not other.stun:
				s.v += axis*(4-speed*.72)
				other.v -= axis*(4-speed*.72)
				for ship in [s,other]:
					ship.stun = 19
					ship.beam = false
					drop(d,ship)
	for p in state.players:
		var s = d.craft[p.id]
		p.x = clampf(p.x,35,765)
		p.y = clampf(p.y,35,565)
		if not s.beam:
			drop(d,s)
			continue
		if s.target<0:
			var best = 62.
			for k in 13:
				var a = d.animals[k]
				var dist = pos(p).distance_to(pos(a))
				if a.owner<0 and not a.wait and dist<best:
					best = dist
					s.target = k
		if s.target<0: continue
		var pet = d.animals[s.target]
		if pos(p).distance_to(pos(pet))>78:
			drop(d,s)
			continue
		pet.owner = p.id
		s.lift += 1
		s.progress = int(100.*s.lift/[38,63,88,119][pet.kind])
		if s.progress>=100:
			s.bonus = [1,2,3,7][pet.kind]
			s.flash = 38
			if not state.practice: p.score += s.bonus
			pet.wait = 840 if pet.kind==3 else 125
			drop(d,s)
