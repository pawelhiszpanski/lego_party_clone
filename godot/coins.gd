extends "res://parts.gd"

const Runner = preload("res://runner.gd")
var lens = Camera3D.new()
var crew = []
var tokens = []
var spins = []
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
	shape(lens,Vector3(0,0,-46),Vector3(26,15,1),sky,"plane")
	shape(self,Vector3.ZERO,Vector3(16,12,1),shader_mat(preload("res://mint.gdshader")),"plane").rotation.x = -PI/2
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
	for i in 4:
		var actor = Runner.new()
		add_child(actor)
		crew.append(actor)
		actor.visible = false
	for i in 6: make_token()
	visible = false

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

func make_token():
	var token = mount(self,Vector3.ZERO,"Coin")
	tokens.append(token)
	var glow = shader_mat(preload("res://bloom.gdshader"))
	glow.set_shader_parameter("tint",Color("ffb31f98"))
	shape(token,Vector3.UP*.017,Vector3(1.52,1.52,1),glow,"plane").rotation.x = -PI/2
	halo(token,.032,.285,.014,gold)
	var spin = mount(token,Vector3.UP*.48)
	spins.append(spin)
	var medal = mount(spin,Vector3.ZERO)
	medal.rotation.x = PI/2
	disc(medal,0,.68,.13,gold)
	for side in [-1,1]:
		halo(medal,.07*side,.289,.036,shine)
		disc(medal,.074*side,.5,.015,paint("ed8817",true))
		box(medal,Vector3.UP*.093*side,Vector3(.24,.041,.24),shine).rotation.y = PI/4

func place(data):
	return Vector3((data.x-400.)*.02,0.,(data.y-300.)*.02)

func play(state,dt,t):
	var present = 0
	for p in state.players:
		var id = int(p.id)
		present |= 1<<id
		var actor = crew[id]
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
	for i in tokens.size():
		var token = tokens[i]
		token.visible = state.phase==2 and i<state.coins.size()
		if not token.visible: continue
		token.position = place(state.coins[i])
		spins[i].rotation = Vector3(-.72,0,0)
		spins[i].rotate_object_local(Vector3.UP,t*3.4+i*.7)
		spins[i].position.y = .47+.068*sin(t*4+i)
	for beacon in beacons: beacon.rotation.y = t*2.7

func leave():
	visible = false
	for actor in crew: actor.visible = false
