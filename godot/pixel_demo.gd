extends RefCounted

var targets = []
var human = -1
var next = [0.,0.,0.,0.]

func start(state):
	state.pixel = []
	for stage in 3:
		var mask = 0
		while true:
			mask = 0
			var count = 0
			for row in 5:
				var half = randi_range(1,7)
				var line = half | ((half&1)<<4) | ((half&2)<<2)
				mask |= line<<(row*5)
				for j in 5: count += (line>>j)&1
			if count>=7+3*stage and count<=9+3*stage: break
		targets.append(mask)
	for i in 4: state.pixel.append({"target":targets[0],"board":0,"cursor":12,"stage":0})

func action(state,p,delta):
	var a = state.pixel[p.id]
	if a.stage==3: return
	if delta:
		var k = a.cursor+delta
		if k>=0 and k<25 and (abs(delta)==5 or k/5==a.cursor/5): a.cursor=k
		return
	a.board ^= 1<<a.cursor
	if a.board==a.target:
		a.stage += 1
		p.score = a.stage
		if a.stage<3:
			a.target = targets[a.stage]
			a.board = 0
			a.cursor = 12

func advance(state,u):
	for p in state.players:
		var a = state.pixel[p.id]
		if a.stage==3: return true
		if human==p.id or u<next[p.id]: continue
		next[p.id] = u+.21+p.id*.027
		var diff = a.target^a.board
		var k = 0
		while not (diff & (1<<k)): k += 1
		var dy = int(k/5)-int(a.cursor/5)
		action(state,p,signi(dy)*5 if dy else signi(k-a.cursor))
		if a.stage==3: return true
	return false
