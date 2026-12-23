extends "res://astronaut.gd"

var neon = paint("68ccff",true)
var beam_mat = paint("7cffff30",true)
var ring
var beam
var lamp
var plus
var shadow
var glow = shader_mat(preload("res://bloom.gdshader"))
var shimmer = []
var check
var nickname = ""
var confirmed = false
var age = -2.0
var cheer = 3.0
var offset = 0.0

func _ready():
	shape(self,Vector3.UP*.012,Vector3(4.6,4.6,1),glow,"plane").rotation.x = -PI/2
	shape(self,Vector3(0,.82,-.24),Vector3(2.9,2.52,1),glow,"plane")
	check = mount(self,Vector3(.78,2.66,.47))
	var green = paint("62ffac",true)
	shape(check,Vector3.ZERO,Vector3(.51,.51,.1),green)
	box(check,Vector3(-.072,-.025,.062),Vector3(.155,.06,.02),INK).rotation.z = -.77
	box(check,Vector3(.058,.006,.062),Vector3(.234,.06,.02),INK).rotation.z = .88
	for i in 13:
		var a = i*2.4
		shimmer.append(shape(self,Vector3(.89*sin(a),0,.81*cos(a)),Vector3(.028,.052,.028),neon,"box"))
	disc(self,.05,2.52,.16,INK)
	disc(self,.13,2.42,.09,neon)
	disc(self,.2,2.49,.12,"36416a")
	disc(self,.27,2.29,.04,"111932")
	halo(self,.29,1.08,.025,neon)
	halo(self,.3,.85,.009,neon)
	for i in 24:
		var spoke = mount(self,Vector3.ZERO)
		spoke.rotation.y = TAU*i/24
		box(spoke,Vector3(0,.3,.965),Vector3(.065,.012,.11),neon if i%3==0 else "667aa1")
	ring = halo(self,.4,.96,.012,neon)
	beam = disc(self,2.4,1.83,4.2,beam_mat)
	plus = mount(self,Vector3.UP)
	for i in 2:
		box(plus,Vector3.ZERO,Vector3(.45,.088,.09),neon).rotation.z = i*PI/2
	lamp = OmniLight3D.new()
	add_child(lamp)
	lamp.position = Vector3(0,.62,.56)
	lamp.omni_range = 2.15
	var shade = shader_mat(preload("res://bloom.gdshader"))
	shade.set_shader_parameter("tint",Color("010314f0"))
	shadow = shape(self,Vector3.UP*.315,Vector3(1.86,1.38,1),shade,"plane")
	shadow.rotation.x = -PI/2
	build_suit()

func update_player(p):
	if p.is_empty():
		if nickname: age = -.001
		nickname = ""
		confirmed = false
		return
	if nickname != p.name:
		age = 0
		cheer = 3
	nickname = p.name
	customize(p)
	if p.ready and not confirmed: cheer = 0
	confirmed = bool(p.ready)

func animate(dt,t):
	age += dt if nickname else -dt
	cheer += dt
	var u = t+offset
	var power = smoothstep(-.65,0.,age)
	var target = Color("57ff99") if confirmed else tint.lightened(.23)
	neon.albedo_color = Color("488cd1").lerp(target,power)
	glow.set_shader_parameter("tint",Color(neon.albedo_color,.49+.09*sin(2*u)))
	check.visible = confirmed
	check.position.y = 2.67+.05*sin(3*u)
	for i in shimmer.size():
		var spark = shimmer[i]
		var f = fposmod(u*.54+i*.347,1.)
		spark.position.y = .34+f*(2.5 if abs(age)<.84 else 1.04)
		spark.scale.y = .052*sin(f*PI)
		spark.visible = i<6 or abs(age)<.84
	lamp.light_color = neon.albedo_color
	lamp.light_energy = .38+power*.69+.13*sin(3*u)
	plus.visible = age < -.55
	plus.position.y = 1.18+.08*sin(2*u)
	plus.rotation.y = -.12*position.x
	ring.position.y = .38+.115*(1+sin(2.4*u))
	beam.visible = abs(age)<.84
	beam_mat.albedo_color = Color(neon.albedo_color,.38*(1.-smoothstep(.15,.84,abs(age))))
	body.visible = age>-.64
	shadow.visible = body.visible
	if not body.visible: return
	var land = smoothstep(.16,.76,age)
	var hop = maxf(0.,1.-pow((cheer-.35)/.35,2))
	body.position.y = .32+(1-land)*.64+.34*hop+.016*sin(3*u)
	var growth = smoothstep(0.,.48,age) if nickname else power
	body.scale = Vector3.ONE*maxf(.001,growth)
	body.scale.y *= 1+.012*sin(3*u)-.075*exp(-pow((age-.79)*14,2))
	body.rotation.y = -.085*position.x
	head.rotation = Vector3(.075+.05*sin(2*u),.21*sin(u)*cos(.64*u),.065*sin(1.41*u))
	var wave = smoothstep(.78,1.18,age)*(1.-smoothstep(2.17,2.64,age))
	wave = maxf(wave,smoothstep(.86,1.,sin(.53*u)))
	arms[0].rotation.z = -.25-.08*sin(2*u)-1.68*hop
	arms[1].rotation.z = .25+.08*sin(2*u)+maxf(wave*(1.9+.38*sin(14*u)),1.68*hop)
	blink_eyes(u)
