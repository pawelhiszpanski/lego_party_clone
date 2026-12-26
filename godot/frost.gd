extends "res://arena3d.gd"

var tags = []
var arrows = []
var trails = []
var last_zones = []
var previous = -1

func build(texture,environment):
	super.build(texture,environment)
	position.x = 1850
	deck_mesh.material_override = shader_mat(preload("res://ice.gdshader"))
	for k in 12:
		var tag = Label3D.new()
		add_child(tag)
		tag.font_size = 68
		tag.pixel_size = .009
		tag.outline_size = 16
		tag.outline_modulate = Color("163264")
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tags.append(tag)
	for i in 4:
		var arrow = mount(self,Vector3.ZERO)
		var tint = crew[i].ring_color
		var shaft = box(arrow,Vector3.ZERO,Vector3.ONE,tint)
		var head = mount(arrow,Vector3.ZERO)
		for side in [-1,1]:
			box(head,Vector3(-.2,0,side*.18),Vector3(.61,.14,.17),tint).rotation.y = side*.73
		var lock = halo(arrow,0,.59,.056,shine)
		arrows.append([arrow,shaft,head,lock])
		var trail = []
		for j in 12:
			trail.append(box(self,Vector3.ZERO,Vector3.ONE,tint))
		trails.append(trail)
	for side in [-1,1]:
		for j in 18:
			var crystal = box(self,Vector3((j-8.5)*.88,-.3,side*6.66),Vector3(.35,.45+.44*abs(sin(j*2.7)),.38),"93ddff")
			crystal.rotation.z = .5*cos(j*2.)
			crystal.rotation.y = .76

func play(state,dt,t):
	var data = state.ice
	if last_zones!=data.zones:
		last_zones = data.zones.duplicate(true)
		var seeds = PackedVector3Array()
		for k in 12:
			var z = data.zones[k]
			seeds.append(Vector3(z[0],z[1],z[2]))
			tags[k].position = Vector3((z[0]-400)*.02,.43,(z[1]-300)*.02)
			tags[k].text = str(int(z[2]))
		deck_mesh.material_override.set_shader_parameter("zones",seeds)
		for actor in crew: actor.visible = false
	super.play(state,dt,t)
	for i in 4:
		var actor = crew[i]
		var s = data.skaters[i]
		var arrow = arrows[i]
		arrow[0].visible = actor.visible and data.mode==0
		arrow[0].position = actor.position+Vector3.UP*.15
		arrow[0].rotation.y = -atan2(s.dy,s.dx)
		var length = .52+s.power*.021
		arrow[1].scale = Vector3(length,.11,.155)
		arrow[1].position.x = .55+length*.5
		arrow[2].position.x = .55+length
		arrow[3].visible = bool(s.locked)
		var skating = data.mode==1 and actor.visible
		actor.body.rotation.x = -.52*actor.running if skating else 0.
		actor.body.rotation.z = .22*sin(t*9+i) if skating else 0.
		var path = trails[i]
		for j in range(11,-1,-1):
			var bit = path[j]
			bit.visible = skating and actor.running>.18
			if not skating or previous!=1: bit.position = actor.position
			elif j: bit.position = path[j-1].position
			else: bit.position = actor.position+Vector3.UP*.045
			bit.scale = Vector3.ONE*(.04+.22*(1.-j/12.))
			bit.rotation.y = t*5+j
	previous = data.mode
