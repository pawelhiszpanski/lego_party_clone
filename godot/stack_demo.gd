extends RefCounted

var action = false
var human = -1
var ticks = 0

func start(state):
	state.time_left = 45
	state.stack = []
	for i in 4:
		state.stack.append({"height":0,"side":0,"offset":-120,"cool":0,"hit":0,"travel":0,"rows":[[0,0,100,100]]})

func advance(state,u,selected):
	if action: human = selected
	while ticks<int(u*60):
		ticks += 1
		for p in state.players:
			var s = state.stack[p.id]
			if s.cool:
				s.cool -= 1
				continue
			var speed = 3+mini(4,int(s.height/6))
			var center = 120 if s.travel<120 else 360
			s.travel = center if s.travel<center and s.travel+speed>center else (s.travel+speed)%480
			s.offset = (absi(s.travel-240)-120)*(-1 if s.side<2 else 1)
			if action if p.id==human else (abs(s.offset)<7+p.id*4 and randf()<.24):
				place(s)
				if not state.practice: p.score = s.height
		action = false
		if not state.practice:
			state.time_left = 45-int(ticks/60)
			if ticks>=2700: return true
	return false

func place(s):
	var row = s.rows.back().duplicate()
	var axis = s.side%2
	var size = axis+2
	var diff = absi(s.offset)
	s.hit = -1
	if diff<row[size]:
		if diff<=7:
			s.hit = 2
		else:
			s.hit = 1
			row[axis] += s.offset/2.0
			row[size] -= diff
		s.rows.append(row)
		if s.rows.size()>12: s.rows.pop_front()
		s.height += 1
		s.side = (s.side+1)%4
	s.cool = 32 if s.hit<0 else 12
	s.travel = 0
	s.offset = -120 if s.side<2 else 120
