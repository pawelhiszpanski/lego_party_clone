extends "res://arena3d.gd"

var guns = []
var beams = []
var shields = []
var bars = []
var pillars = []
var flare = paint("ff4369",true)

func build(texture,environment):
	super.build(texture,environment)
	position.x = 1100
	for i in 4:
		var actor = crew[i]
		actor.show_rewards = false
		var gun = mount(actor,Vector3.UP*.56)
		box(gun,Vector3(.29,0,.49),Vector3(.22,.23,.68),"12182e")
		box(gun,Vector3(.29,.06,.54),Vector3(.15,.16,.53),actor.ring_color)
		box(gun,Vector3(.29,0,.83),Vector3(.19,.18,.07),ice)
		guns.append(gun)
		var beam = mount(self,Vector3.ZERO)
		box(beam,Vector3.ZERO,Vector3(.12,.12,1),actor.ring_color)
		box(beam,Vector3.ZERO,Vector3(.048,.15,1),shine)
		beams.append(beam)
		shields.append(shape(self,Vector3.ZERO,Vector3.ONE*1.6,paint("56ecff55",true)))
		var bar = mount(actor,Vector3(0,1.28,-.3))
		box(bar,Vector3.ZERO,Vector3(1.13,.05,.17),"0d1134")
		for j in 4:
			box(bar,Vector3((j-1.5)*.27,.04,0),Vector3(.23,.04,.11),actor.ring_color)
		bars.append(bar)

func make_cover(data):
	for wall in data:
		var node = mount(self,Vector3((wall[0]-400)*.02,0,(wall[1]-300)*.02))
		var d = wall[2]*.04
		disc(node,.33,d,.69,"181930")
		for y in [.12,.56]: halo(node,y,d*.49,.04,flare)
		disc(node,.72,d,.14,steel)
		disc(node,.81,d*.85,.07,"20284a")
		halo(node,.86,d*.34,.02,ice)
		for j in 6:
			var arm = mount(node,Vector3.ZERO)
			arm.rotation.y = TAU*j/6.
			box(arm,Vector3(0,.88,d*.25),Vector3(.11,.06,d*.1),flare)
		pillars.append(node)

func animate_fall(state,p,actor):
	if state.battle.guns[int(p.id)].out:
		actor.visible = false
		return true
	return false

func play(state,dt,t):
	if pillars.is_empty(): make_cover(state.battle.cover)
	super.play(state,dt,t)
	for node in shields+beams: node.visible = false
	for p in state.players:
		var id = int(p.id)
		var actor = crew[id]
		var g = state.battle.guns[id]
		for j in 4: bars[id].get_child(j+1).visible = j<g.hp
		actor.suit.albedo_color = Color.WHITE if g.hit>5 else actor.tint
		shields[id].visible = actor.visible and (g.shield or g.dodge)
		shields[id].position = actor.position+Vector3.UP*.56
		if g.aim>=0:
			var dest = crew[int(g.aim)].position-actor.position
			actor.body.rotation.y = atan2(dest.x,dest.z)
		guns[id].rotation.y = actor.body.rotation.y
		if g.beam and state.phase==12:
			var a = Vector3((g.ray[0]-400)*.02,.58,(g.ray[1]-300)*.02)
			var b = Vector3((g.ray[2]-400)*.02,.58,(g.ray[3]-300)*.02)
			var beam = beams[id]
			beam.visible = true
			beam.position = (a+b)*.5
			beam.rotation.y = atan2(b.x-a.x,b.z-a.z)
			beam.scale = Vector3(g.beam/7.,g.beam/7.,maxf(.01,a.distance_to(b)))
