extends RefCounted

var action = false
var human = -1
var ticks = 0
var delay = 90
var approach = 0
var first = 0

func start(state):
	state.time_left = 60
	state.rescue = {"target":-1,"winner":-1,"pads":[168,108,144,195,120,92,162],"ships":[]}
	for i in 4:
		state.rescue.ships.append({"vx":0.,"vy":0.,"jet":false,"bump":0,"hold":0,"tilt":0.,"ground":-1})
	for i in state.players.size():
		var p = state.players[i]
		p.x = 400+(i-(state.players.size()-1)*.5)*155
		p.y = 325.

func advance(state,u,selected):
	var stick = Input.get_axis("ui_left","ui_right")
	if stick or action: human = selected
	while ticks<int(u*60):
		ticks += 1
		step(state,stick)
		action = false
		if not state.practice:
			state.time_left = 60-int(ticks/60)
			if ticks>=3600: return true
	return false

func step(state,stick):
	var r = state.rescue
	if delay>0:
		delay -= 1
		if not delay:
			var options = range(7)
			options.erase(r.target)
			for s in r.ships:
				options.erase(s.ground)
				s.hold = 0
			r.target = options.pick_random()
			approach = ticks
			first = (first+1)%state.players.size()
			r.winner = -1
	for p in state.players:
		var s = r.ships[p.id]
		var steer = stick
		s.jet = Input.is_key_pressed(KEY_SPACE) or action
		if p.id!=human:
			var dx = 64+r.target*112-p.x
			var rank = (state.players.find(p)-first+state.players.size())%state.players.size()
			var turn = (ticks-approach)%660
			var waiting = delay>0 or turn<rank*135 or turn>rank*135+226
			var home = 100+state.players.find(p)*190
			if abs(home-64-r.target*112)<65: home += 100 if home<400 else -100
			var distance = home-p.x if waiting else dx
			var cruising = abs(distance)>40 or waiting
			var desired = clampf((distance-s.vx*10.)/65.,-.98,.98) if p.y>226 or not cruising else 0.
			steer = clampf((desired-s.tilt)/.046,-1.,1.)
			s.jet = cruising and p.y+s.vy*7<254+rank*24
		s.old = p.y
		s.bump = maxi(0,s.bump-1)
		s.tilt = clampf(s.tilt+steer*.046,-1.12,1.12)
		s.vx = lerpf(s.vx,sin(s.tilt)*(6.2 if s.jet else 2.8),.19)
		s.vy = clampf(s.vy+(.4*cos(s.tilt*.6) if s.jet else 0.)-.16,-3.8,4.5)
		p.x += s.vx
		p.y += s.vy
	for p in state.players:
		for q in state.players:
			if p.id<=q.id: continue
			var d = Vector2(p.x-q.x,p.y-q.y)
			if d.length()>=40: continue
			var axis = d.normalized() if d else Vector2.RIGHT
			var push = axis*(40-d.length())*.5
			p.x += push.x
			p.y += push.y
			q.x -= push.x
			q.y -= push.y
			var s = r.ships[p.id]
			var other = r.ships[q.id]
			var speed = axis.dot(Vector2(s.vx-other.vx,s.vy-other.vy))
			if speed<0:
				var impulse = axis*(1.5-.85*speed)
				s.vx += impulse.x
				s.vy += impulse.y
				other.vx -= impulse.x
				other.vy -= impulse.y
				if abs(axis.x)<.35:
					var deflect = 3.8 if p.x>=q.x else -3.8
					s.vx += deflect
					other.vx -= deflect
				s.bump = 8
				other.bump = 8
	for p in state.players:
		var s = r.ships[p.id]
		s.ground = -1
		p.x = clampf(p.x,20,780)
		if p.y>365:
			p.y = 365.
			s.vy = 0.
		for k in 7:
			var dx = p.x-64-k*112
			var top = r.pads[k]+24
			if abs(dx)>=60 or p.y>top: continue
			if s.old<top-.01:
				p.x = 64+k*112+signf(dx)*60
				s.vx *= -.42
			else:
				p.y = top
				if abs(dx)<=31 and abs(s.tilt)<=.14 and abs(s.vx)<=.8 and s.vy<=0 and not s.bump:
					s.ground = k
					s.vy = 0.
					s.vx = 0.
				else:
					s.vy = 2.35
					if abs(dx)>31: s.vx = -signf(dx)*1.7
					s.bump = 6
		if delay: continue
		s.hold = s.hold+1 if s.ground==r.target else 0
		if s.hold==60:
			r.winner = p.id
			delay = 60
			if not state.practice: p.score += 1
