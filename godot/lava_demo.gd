extends RefCounted

var action = false
var human = -1

func start(state):
	var data = {"height":-145.,"ticks":0,"ledges":[120],"climbers":[]}
	state.lava = data
	for k in 36:
		var x = data.ledges[-1]
		data.ledges.append(clampi(x+randi_range(58,101)*(1 if x<120 else -1),48,192))
	for i in 4:
		data.climbers.append({"x":120.,"h":0.,"vy":0.,"ground":0,"best":0,"grace":6,"buffer":0,"boost":0,"high":0,"dead":false,"wait":12*i,"target":1})

func advance(state,u,selected):
	var stick = Input.get_axis("ui_left","ui_right")
	if stick or action: human = selected
	while state.lava.ticks<int(u*60):
		var done = step(state,stick)
		action = false
		if done: return true
	return false

func step(state,stick):
	var d = state.lava
	d.ticks += 1
	d.height += .65+.0011*d.ticks
	var alive = []
	var summit = false
	for p in state.players:
		var s = d.climbers[p.id]
		if s.dead: continue
		var move = stick
		if s.boost: s.boost -= 1
		if human==p.id:
			if action: s.buffer = 10
		else:
			if s.wait: s.wait -= 1
			elif s.ground>=0:
				s.target = mini(36,s.ground+(2 if s.high else 1))
				s.buffer = 10
			move = clampf((d.ledges[s.target]-s.x)/5.,-1.,1.) if s.ground<0 else 0.
		if s.buffer and s.grace:
			s.vy = 11.5 if s.high else 8.5
			s.high = 0
			s.grace = 0
			s.buffer = 0
			s.ground = -1
		if s.buffer: s.buffer -= 1
		s.x = clampf(s.x+move*(5.8 if s.boost else 4.2),12,228)
		if s.ground>=0 and absf(s.x-d.ledges[s.ground])>48: s.ground = -1
		if s.ground<0:
			if s.grace: s.grace -= 1
			var k = floori(s.h/80.)
			s.vy -= .32
			s.h += s.vy
			if k>=0 and k<=36 and s.vy<=0 and s.h<=80*k and absf(s.x-d.ledges[k])<=48:
				s.ground = k
				s.grace = 6
				s.h = k*80.
				s.vy = 0.
				s.wait = 7+4*p.id
				if k>s.best:
					s.best = k
					p.score = k
					if k%8==4: s.high = 1
					if k%8==0: s.boost = 240
		if s.h<=d.height: s.dead = true
		else:
			alive.append(p)
			if s.best==36: summit = true
	if alive.size()==1: alive[0].score = 36
	return summit or alive.size()<=1
