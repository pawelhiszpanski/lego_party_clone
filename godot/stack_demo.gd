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
			s.travel = (s.travel+3+mini(4,int(s.height/6)))%480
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
			row[size] = mini(100,row[size]+8)
			var limit = int((100-row[size])/2)
			row[axis] = clampi(row[axis],-limit,limit)
		else:
			s.hit = 1
			var cut = mini(diff,row[size]-24)
			row[axis] += signi(s.offset)*int(cut/2)
			row[size] -= cut
		s.rows.append(row)
		if s.rows.size()>12: s.rows.pop_front()
		s.height += 1
		s.side = (s.side+1)%4
	s.cool = 32 if s.hit<0 else 12
	s.travel = 0
	s.offset = -120 if s.side<2 else 120
