extends "res://arena3d.gd"

var ring
var trails = []
var shields = []
var sparks = []
var impact = 0.
var previous = 0
var origin = Vector3.ZERO

func build_surface():
	position.x = 800
	lens.size = 12.6
	lens.v_offset = .14
	ring = mount(self,Vector3.ZERO)
	var ember = paint("ff562e",true)
	var neon = paint("ffbd51",true)
	disc(ring,-.52,10.6,.68,"16152e")
	disc(ring,-.26,11.12,.28,"47355e")
	disc(ring,-.065,11.,.12,"252845")
	halo(ring,-.39,5.34,.064,ember)
	halo(ring,.015,5.47,.055,neon)
	halo(ring,.012,5.21,.021,ember)
	for j in 4:
		halo(ring,.008,1.22*(j+1),.012,paint("565680",true))
	for j in 48:
		var arm = mount(ring,Vector3.ZERO)
		arm.rotation.y = TAU*j/48
		box(arm,Vector3(0,.01,5.34),Vector3(.32,.016,.105),ember if j%3 else shine)
		if j%4: continue
		box(arm,Vector3(0,-.28,5.54),Vector3(.92,.44,.28),"46466f")
		box(arm,Vector3(0,-.048,5.54),Vector3(.69,.035,.15),ice)
		for side in [-1,1]:
			box(arm,Vector3(.147*side,.018,4.52),Vector3(.36,.02,.08),neon).rotation.y = side*.59
	for side in [-1,1]:
		box(ring,Vector3(.55*side,.018,0),Vector3(.09,.022,1.05),shine)
	halo(ring,.012,1.15,.027,neon)
	for i in 4:
		shields.append(halo(self,.1,.65,.045,ice))
		var tail = mount(self,Vector3.ZERO)
		for j in 3:
			box(tail,Vector3((j-1)*.18,.43,-.86),Vector3(.075,.085,1.55 if j==1 else 1.),shine if j==1 else ember)
		trails.append(tail)
	for i in 20:
		sparks.append(box(self,Vector3.ZERO,Vector3(.065,.065,.24),neon if i%2 else shine))

func animate_fall(state,p,actor):
	var f = state.sumo.fighters[int(p.id)]
	if not f.out and f.lives:
		actor.scale = Vector3.ONE
		actor.rotation.z = 0.
		return false
	# Keep the server position at the rim while the suit tumbles into space.
	var age = (48-f.out+state.get("result_ticks",0))/60.
	if age>.55 or not actor.visible:
		actor.visible = false
		return true
	var edge = place(p)
	actor.position = edge+edge.normalized()*age*5.+Vector3.UP*(age*3.-age*age*15.)
	actor.rotation.z = age*8.
	actor.scale = Vector3.ONE*maxf(.01,1.-age*1.8)
	actor.badge.visible = false
	return true

func play(state,dt,t):
	var s = state.sumo
	lens.size = 9.+3.6*s.radius/275.
	ring.scale = Vector3(s.radius/275.,1,s.radius/275.)
	for node in shields+trails: node.visible = false
	var closest = INF
	if s.hits>previous:
		impact = .3
		for a in state.players:
			for b in state.players:
				if a.id==b.id: continue
				var distance = place(a).distance_to(place(b))
				if distance<closest:
					closest = distance
					origin = (place(a)+place(b))*.5+Vector3.UP*.58
	previous = s.hits
	impact = maxf(0.,impact-dt)
	lens.h_offset = sin(t*112.)*impact*.24
	for i in sparks.size():
		var spark = sparks[i]
		spark.visible = impact>0
		spark.rotation.y = i*2.4
		spark.position = origin+Vector3(sin(i*2.4),i%4*.24,cos(i*2.4))*(.3-impact)*6
	super.play(state,dt,t)
	for p in state.players:
		var id = int(p.id)
		var f = s.fighters[id]
		var actor = crew[id]
		if not actor.visible or f.out: continue
		shields[id].visible = f.shield>0
		shields[id].position = actor.position+Vector3.UP*(.45+.32*sin(t*12))
		trails[id].visible = f.dash>0
		trails[id].position = actor.position
		trails[id].rotation.y = actor.heading

func leave():
	super.leave()
	previous = 0
	impact = 0.
