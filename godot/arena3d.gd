extends "res://parts.gd"

const Runner = preload("res://runner.gd")
var lens = Camera3D.new()
var crew = []
var deck_mesh
var beacons = []
var gold = paint("ffb329",true)
var shine = paint("fff3ac",true)
var ice = paint("63f8ff",true)
var steel = paint("526395")

func build(texture,environment):
	position.x = 200
	steel.roughness = .68
	add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 13.65
	lens.environment = environment
	lens.position = Vector3(0,20,16)
	lens.look_at(global_position,Vector3.UP)
	lens.v_offset = .35
	var sky = paint("8b77c0",true)
	sky.albedo_texture = texture
	shape(lens,Vector3(0,0,-46),Vector3(29,16.5,1),sky,"plane")
	build_surface()
	for i in 4:
		var actor = Runner.new()
		add_child(actor)
		crew.append(actor)
		actor.visible = false
	visible = false

func build_surface():
	deck_mesh = shape(self,Vector3.ZERO,Vector3(16,12,1),shader_mat(preload("res://mint.gdshader")),"plane")
	deck_mesh.rotation.x = -PI/2
	box(self,Vector3(0,-.52,0),Vector3(16.7,.98,12.7),"171935")
	box(self,Vector3(0,-.45,0),Vector3(16.76,.08,12.76),ice)
	for side in [-1,1]:
		rail(8,side,false)
		rail(6,side,true)
		for end in [-1,1]:
			var tower = mount(self,Vector3(8.27*side,-.13,6.27*end))
			disc(tower,-.28,1.15,1.16,"485486")
			disc(tower,.13,1.18,.09,gold)
			disc(tower,.36,1.,.16,"171932")
			halo(tower,.46,.39,.04,ice)
			disc(tower,.47,.59,.08,steel)
			beacons.append(box(tower,Vector3.UP*.55,Vector3(.51,.08,.102),shine))

func rail(count,side,vertical):
	var frame = mount(self,Vector3.ZERO)
	if vertical: frame.rotation.y = PI/2
	var z = (14-count+.195)*side
	for i in count:
		var segment = mount(frame,Vector3(2*i-count+1,0,z))
		box(segment,Vector3.ZERO,Vector3(1.96,.21,.38),steel)
		box(segment,Vector3.UP*.12,Vector3(1.75,.048,.22),"1b2646")
		box(segment,Vector3.UP*.15,Vector3(1.41,.03,.066),gold if i%3==0 else ice)
		for sign_ in [-1,1]:
			box(segment,Vector3(.8*sign_,.146,0),Vector3(.083,.043,.15),"adc1e4")

func place(data):
	return Vector3((data.x-400.)*.02,0.,(data.y-300.)*.02)

func play(state,dt,t):
	var present = 0
	for p in state.players:
		var id = int(p.id)
		present |= 1<<id
		var actor = crew[id]
		if animate_fall(state,p,actor): continue
		var target = place(p)
		if not actor.visible: actor.enter(p,target)
		# Separate labels only. The server permits overlapping player positions.
		var shift = 0.
		for other in state.players:
			if other.id!=p.id and target.distance_to(place(other))<.88:
				shift += .38 if other.id<p.id else -.38
		actor.label_shift = lerpf(actor.label_shift,shift,1.-exp(-dt*20.))
		actor.follow(p,target,dt,t)
		if state.phase==4 and p.name in state.result.winners:
			actor.celebrate(state.result_ticks/60.)
	for i in crew.size():
		if not (present & (1<<i)): crew[i].visible = false
	for beacon in beacons: beacon.rotation.y = t*2.7

func animate_fall(_state,_player,_actor):
	return false

func leave():
	visible = false
	for actor in crew: actor.visible = false
