extends "res://arena3d.gd"

var shell
var fuse = []
var circle
var glow = paint("ff4620",true)
var lamp = OmniLight3D.new()
var carrier = -1
var from = Vector3.ZERO
var flight = 1.
var burst
var fragments = []
var wave
var fireball
var shock = paint("ffcb68",true)
var reactor = shader_mat(preload("res://reactor.gdshader"))

func build(texture,environment):
	super.build(texture,environment)
	position.x = 300
	lens.size = 14.65
	lens.v_offset = .68
	deck_mesh.material_override = reactor
	steel.albedo_color = Color("7a435d")
	gold.albedo_color = Color("ffcd4c")
	for i in 2:
		var frame = mount(self,Vector3.ZERO)
		frame.rotation.y = PI*i/2.
		for side in [-1,1]:
			for j in range(-4,5):
				var strip = box(frame,Vector3(j*.21,.014,(5.64+i*2)*side),Vector3(.108,.025,.225),gold)
				strip.rotation.y = .52
	build_bomb()
	build_burst()

func build_bomb():
	shell = mount(self,Vector3.ZERO,"PlasmaBomb")
	shape(shell,Vector3.ZERO,Vector3.ONE*.89,"231830","shell")
	halo(shell,0,.423,.047,glow)
	halo(shell,.19,.39,.027,gold)
	disc(shell,.422,.36,.15,"483444")
	disc(shell,.502,.32,.052,gold)
	var cable = box(shell,Vector3(.068,.626,0),Vector3(.072,.245,.072),"ffd39f")
	cable.rotation.z = -.53
	shape(shell,Vector3(.13,.74,0),Vector3.ONE*.164,shine)
	for i in 8:
		fuse.append(box(shell,Vector3.ZERO,Vector3.ONE*.05,shine if i%2 else glow))
	circle = mount(self,Vector3.ZERO,"PassRadius")
	halo(circle,.04,1.2,.025,glow)
	for i in 12:
		var tick = mount(circle,Vector3.ZERO)
		tick.rotation.y = i*TAU/12
		box(tick,Vector3(0,.05,1.09),Vector3(.082,.023,.16),glow)
	add_child(lamp)
	lamp.light_color = Color("ff5721")
	lamp.omni_range = 3.2

func build_burst():
	burst = mount(self,Vector3.ZERO,"Detonation")
	fireball = shape(burst,Vector3.UP*.58,Vector3.ONE,shine)
	wave = halo(burst,.081,1.,.026,shock)
	for i in 42:
		var color = [shine,gold,glow,"492f4b"][i%4]
		fragments.append(shape(burst,Vector3.ZERO,Vector3.ONE,color,"ball" if i<18 else "box"))
	burst.visible = false

func play(state,dt,t):
	super.play(state,dt,t)
	var b = state.bomb
	var id = int(b.holder)
	var ended = state.phase==4
	var active = not ended and id>=0 and id<crew.size() and crew[id].visible
	circle.visible = active
	shell.visible = active
	burst.visible = ended
	lamp.visible = active or ended
	var rate = 1.-clampf(b.time_left/10.,0.,1.)
	var pulse = .5+.5*cos(t*(5. if b.time_left>5 else 13.))
	ice.albedo_color = Color("ff652c").lerp(Color("ff2046"),rate)
	glow.albedo_color = Color("ff2517").lerp(Color("ffdc56"),pulse)
	reactor.set_shader_parameter("alarm",pulse*rate)
	if ended:
		explode(b,id)
		return
	if not active:
		carrier = -1
		return
	var actor = crew[id]
	if carrier!=id:
		flight = 1. if carrier<0 else 0.
		from = shell.position
		carrier = id
	flight = minf(1.,flight+dt/.32)
	var anchor = actor.position
	circle.position = anchor
	circle.rotation.y = t*.95
	reactor.set_shader_parameter("source_position",Vector2(anchor.x,anchor.z))
	actor.badge.visible = false
	for i in 2: actor.arms[i].rotation.z = (i*2-1)*2.22
	# Keep the fuse clear of the timer when the carrier reaches the far rail.
	var target = anchor + Vector3(0,1.91+.06*pulse,.34*clampf(-anchor.z-4.,0.,1.))
	shell.position = from.lerp(target,flight)+Vector3.UP*(4.*flight*(1.-flight))
	shell.rotation = Vector3(-.43,0,.15*sin(t*4)+TAU*flight)
	shell.scale = Vector3.ONE*(1.+pulse*(.08+.16*rate))
	for i in fuse.size():
		var age = fposmod(t*3+i*.125,1.)
		var dir = Vector3(cos(i*2.4),sin(i*2.4),.15)
		fuse[i].position = Vector3(.13,.74,0)+dir*age*.44
		fuse[i].scale = Vector3.ONE*.091*(1.-age)
	lamp.position = anchor+Vector3.UP*.94
	lamp.light_energy = .84+pulse*1.25

func explode(b,id):
	var u = clampf(b.blast_progress,0.,1.)
	burst.position = place({"x":b.blast_x,"y":b.blast_y})
	burst.visible = u<1.
	reactor.set_shader_parameter("source_position",Vector2(burst.position.x,burst.position.z))
	lamp.position = burst.position+Vector3.UP*1.3
	lamp.light_energy = 9.*pow(1.-u,3.)
	fireball.scale = Vector3.ONE*maxf(.001,1.9*sin(PI*minf(1.,u*1.65)))
	wave.scale = Vector3.ONE*(.36+3.55*sqrt(u))
	shock.albedo_color = Color("fff7a4").lerp(Color("ff4a1b"),u)
	for i in fragments.size():
		var part = fragments[i]
		var a = i*2.4
		var distance = (.35+u*(2.2+i%5))*(.45 if i<18 else 1.)
		part.position = Vector3(cos(a)*distance,maxf(.07,.55+u*(3.3+i%6)-8.*u*u),sin(a)*distance)
		part.rotation = Vector3(u*8,a,u*11)
		var size = (.89 if i<18 else .115)*maxf(.001,1.-u)
		part.scale = Vector3(size,size*(1. if i<18 else 2.8),size)
	if id>=0 and id<crew.size():
		var loser = crew[id]
		loser.visible = u<.95
		loser.badge.visible = false
		loser.body.position.y = .1+2.55*sin(u*PI)
		loser.body.rotation.z = u*TAU*1.6
		loser.body.scale = Vector3.ONE*.505*maxf(.001,1.-smoothstep(.42,.96,u))

func leave():
	super.leave()
	carrier = -1
	for actor in crew:
		actor.body.scale = Vector3.ONE*.505
