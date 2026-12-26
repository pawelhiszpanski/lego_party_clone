extends "res://parts.gd"

const Runner = preload("res://runner.gd")
var lens = Camera3D.new()
var lanes = []
var hot = paint("ff5415",true)
var jump = paint("73ff6c",true)
var boost = paint("3acfff",true)
var stone = paint("454066",true)
var amber = paint("ffce51",true)
var flame = shader_mat(preload("res://magma.gdshader"))

func build(texture,environment):
	position.x = 2250
	add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 13.65
	lens.environment = environment
	lens.position.z = 24
	var sky = paint("874875",true)
	sky.albedo_texture = texture
	shape(self,Vector3(0,0,-12),Vector3(25,14,1),sky,"plane")
	for i in 4:
		var lane = mount(self,Vector3.ZERO)
		var actor = Runner.new()
		lane.add_child(actor)
		actor.visible = false
		actor.show_rewards = false
		actor.scale = Vector3.ONE*.82
		actor.badge.visible = false
		box(lane,Vector3(0,0,-3),Vector3(5.58,10.1,.33),"211536")
		for side in [-1,1]:
			box(lane,Vector3(2.76*side,0,-2.5),Vector3(.05,10.1,.05),actor.ring_color)
			for j in 10:
				var rock = box(lane,Vector3(2.54*side,j-4.5,-2),Vector3(.43,.88,.8),"633556")
				rock.rotation.z = .13*sin(j*4.)
				box(lane,Vector3(2.5*side,j-4.5,-1.56),Vector3(.12,.37,.09),hot)
		var levels = []
		for j in 9:
			var ledge = mount(lane,Vector3.ZERO)
			box(ledge,Vector3(0,-.25,0),Vector3(1.97,.36,.91),"534169")
			var top = box(ledge,Vector3(0,-.07,0),Vector3(2.04,.15,1.08),stone)
			top.rotation.x = .18
			var icon = mount(ledge,Vector3(0,.43,0))
			var gem = box(icon,Vector3.ZERO,Vector3(.36,.36,.36),jump)
			gem.rotation.z = PI/4
			levels.append([ledge,top,icon,gem])
		var pool = mount(lane,Vector3.ZERO)
		shape(pool,Vector3(0,-2.7,1.3),Vector3(5.45,5.4,1),flame,"plane")
		box(pool,Vector3(0,0,1.3),Vector3(5.45,.092,.1),amber)
		for j in 14:
			shape(pool,Vector3((j-6.5)*.37,0,1.35),Vector3(.46,.19,.3),hot)
		var tag = Label3D.new()
		lane.add_child(tag)
		tag.position = Vector3(0,-5.56,2)
		tag.font_size = 50
		tag.pixel_size = .008
		tag.outline_size = 14
		tag.outline_modulate = Color("131135")
		lanes.append({"node":lane,"actor":actor,"levels":levels,"pool":pool,"tag":tag,"camera":0.})
	visible = false

func play(state,dt,t):
	var data = state.lava
	for lane in lanes: lane.node.visible = false
	for idx in state.players.size():
		var p = state.players[idx]
		var s = data.climbers[int(p.id)]
		var lane = lanes[int(p.id)]
		lane.node.visible = true
		lane.node.position.x = (idx-(state.players.size()-1)*.5)*5.89
		var actor = lane.actor
		if not actor.visible and not s.dead: actor.enter(p,Vector3(0,-2.35,.8))
		if data.ticks<2: lane.camera = 0.
		lane.camera = lerpf(lane.camera,maxf(0.,s.h),1.-exp(-dt*11.))
		var base = lane.camera
		var floor_y = clampf((data.height-base)*.021-2.35,-5.03,.15)
		lane.pool.position.y = floor_y
		for j in range(2,16):
			lane.pool.get_child(j).position.y = .065*sin(4*t+j*2.)
		for j in 9:
			var k = int(base/80)+j-3
			var row = lane.levels[j]
			var y = (80*k-base)*.021-2.35
			row[0].visible = k>=0 and k<=36 and y>=floor_y-.25 and y<5.24
			if not row[0].visible: continue
			row[0].position = Vector3((data.ledges[k]-120)*.021,y,0)
			var bonus = k>s.best and k%4==0 and k<36
			var tint = boost if k%8==0 else jump
			row[1].material_override = amber if k==36 else (tint if bonus else (actor.ring_color if k==s.ground else stone))
			row[2].visible = bonus
			row[2].rotation.y = t*3
			row[3].material_override = tint
		actor.visible = not s.dead
		if actor.visible:
			var target = Vector3((s.x-120)*.021,(s.h-base)*.021-2.35,.76)
			actor.follow(p,target,dt,t)
			actor.body.rotation.y = clampf((target.x-actor.position.x)*2.5,-.88,.88)
			actor.badge.visible = false
			actor.body.rotation.z = .12*sin(t*8) if s.ground<0 else 0.
		lane.tag.text = p.name+"   "+(tr("ODPADA") if s.dead else str(int(s.best))+"/36")
		lane.tag.modulate = actor.ring_color.albedo_color
		lane.tag.scale = Vector3.ONE*minf(1.,17./lane.tag.text.length())

func leave():
	visible = false
	for lane in lanes: lane.actor.visible = false
