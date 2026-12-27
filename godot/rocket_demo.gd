extends RefCounted

var action = false
var human = -1
var ticks = 0
var gaps = []

func start(state):
	state.time_left = 60
	state.rocket = {"floor":-65.,"pilots":[],"gaps":[]}
	for k in 14:
		var x = randi_range(335,465)
		gaps.append(x)
		state.rocket.gaps.append(x)
	for i in 4: state.rocket.pilots.append({"dead":false,"vx":0.,"vy":0.,"jet":false,"bump":0})
	for i in state.players.size():
		state.players[i].x = 400+(i-(state.players.size()-1)*.5)*80
		state.players[i].y = 0.

func advance(state,u,selected):
	var stick = Input.get_axis("ui_left","ui_right")
	if stick or action: human = selected
	var r = state.rocket
	while ticks<int(u*60):
		ticks += 1
		var lead = 0.
		var docked = false
		for k in 14: r.gaps[k] = gaps[k]+28*sin(ticks*.032+k*2.3)
		for p in state.players:
			var s = r.pilots[p.id]
			if s.dead: continue
			var k = int((p.y-53)/200)
			var target = r.gaps[k] if k<14 else 400
			if k<14 and p.id in [0,3]: target = (target+400+(-514 if p.id==0 else 514))*.5
			var bot = p.id!=human
			var steer = clampf((target-p.x+sin(ticks*.04+p.id*2)*p.id*12)/25.,-1,1) if bot else stick
			s.jet = ticks>p.id*12 if bot else Input.is_key_pressed(KEY_SPACE) or action
			s.vx = lerpf(s.vx,steer*5.6,.27)
			s.vy = clampf(s.vy+(.29 if s.jet else -.19),-2.2,2.45)
			p.x = clampf(p.x+s.vx,18,782)
			p.y = clampf(p.y+s.vy,0,3000)
			s.bump = maxi(0,s.bump-1)
		for p in state.players:
			var s = r.pilots[p.id]
			if s.dead: continue
			for q in state.players:
				var other = r.pilots[q.id]
				if q.id>=p.id or other.dead: continue
				var delta = Vector2(p.x-q.x,p.y-q.y)
				if delta.length()>=41: continue
				var axis = delta.normalized() if delta else Vector2.RIGHT
				var push = axis*(41-delta.length())*.5
				p.x += push.x
				p.y += push.y
				q.x -= push.x
				q.y -= push.y
				var speed = axis.dot(Vector2(s.vx-other.vx,s.vy-other.vy))
				if speed<0:
					var impulse = axis*(1.6-.85*speed)
					s.vx += impulse.x
					s.vy += impulse.y
					other.vx -= impulse.x
					other.vy -= impulse.y
					s.bump = 9
					other.bump = 9
		for p in state.players:
			var s = r.pilots[p.id]
			if s.dead: continue
			p.x = clampf(p.x,18,782)
			p.y = clampf(p.y,0,3000)
			var row = roundi(p.y/200.)-1
			if row>=0 and row<14:
				for side in [-1,1]:
					for j in 4:
						var x = r.gaps[row]+side*(106+j*52) if j<2 else 400+side*(400-(j-2)*44)
						var d = Vector2(p.x-x,p.y-200*(row+1))
						if d.length()>=52: continue
						var push = d.normalized()*(52-d.length())
						p.x += push.x
						p.y += push.y
						s.vy = -1.5 if d.y<0 else 1.5
						s.bump = 9
			lead = maxf(lead,p.y)
			if not state.practice: p.score = int(p.y)
			if p.y>=3000 and abs(p.x-400)<=67:
				docked = true
				p.score = 3001
		action = false
		r.floor = maxf(r.floor,lead-255)
		var alive = 0
		for p in state.players:
			if p.y<r.floor:
				r.pilots[p.id].dead = true
				p.score = 0
			if not r.pilots[p.id].dead: alive += 1
		state.time_left = 60-int(ticks/60)
		if docked or not alive or (ticks>=3600 and not state.practice): return true
	return false
