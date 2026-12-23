extends "res://parts.gd"

var camera = Camera3D.new()
var stars = []
var sky
var shuttles = []
var rotors = []
var engines = []
var cyan = paint("68faff",true)
var orange = paint("ff9f48",true)

func build_deck():
	add_child(camera)
	camera.fov = 36
	camera.rotation.x = deg_to_rad(-9)
	camera.position = Vector3(0,3.55,11)
	var env = Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b4c3ff")
	env.ambient_light_energy = .48
	camera.environment = env
	for i in 2:
		var light = DirectionalLight3D.new()
		add_child(light)
		light.rotation_degrees = Vector3(-43,-32 if i==0 else 156,0)
		light.light_color = Color("fff3dc" if i==0 else "90beff")
		light.light_energy = .88 if i==0 else 1.53
	sky = paint("ffffff",true)
	sky.albedo_texture = ImageTexture.create_from_image(Image.load_from_file("res://sky.png"))
	shape(self,Vector3(0,0,-49),Vector3(85,48,1),sky,"plane")
	var world = mount(self,Vector3(-1.3,4.2,-19))
	world.rotation_degrees = Vector3(14,0,14)
	shape(world,Vector3.ZERO,Vector3.ONE*4.85,shader_mat(preload("res://planet.gdshader")))
	for i in 13:
		halo(world,0,3.16+.105*i,.046 if i!=9 else .012,paint("ffce9899" if i%3 else "ffcaff71",true))
	shape(self,Vector3(9,2,-23),Vector3.ONE*1.95,shader_mat(preload("res://planet.gdshader")))
	for i in 18:
		var rock = shape(self,Vector3(randf_range(-12,12),randf_range(-1,5),-13),Vector3.ONE*randf_range(.046,.27),"55406e","rock")
		rock.rotation = Vector3(randf(),randf(),randf())
		rotors.append(rock)
	for i in 105:
		var star = shape(self,Vector3(randf_range(-16,16),randf_range(-5,7),randf_range(-18,-6)),Vector3(.024,.024,.1),cyan,"box")
		stars.append(star)
	for i in 2:
		var ship = mount(self,Vector3(0,3.3+i*1.1,-10-i*4))
		shuttles.append(ship)
		shape(ship,Vector3.ZERO,Vector3(1,.21,.38),"e4faff")
		shape(ship,Vector3(.09,.08,0),Vector3(.42,.155,.25),"203363")
		box(ship,Vector3(-.2,0,0),Vector3(.25,.05,.95),"969dd4").rotation.y = .34
		shape(ship,Vector3(-.65,0,0),Vector3(.72,.087,.19),cyan)
	for x in range(-5,6):
		for z in range(-3,4):
			box(self,Vector3(x*1.65,-.12,z*1.7),Vector3(1.634,.23,1.683),"263264" if (x+z)%2 else "293869")
		box(self,Vector3(x*1.65,0,2.52),Vector3(1.32,.014,.025),cyan)
	for i in 4:
		box(self,Vector3(0,i*.22,-4),Vector3(19,.21,.74),"323654")
		box(self,Vector3(0,i*.22,-3.61),Vector3(19,.03,.04),cyan if i==3 else "697bab")
	for s in [-1,1]:
		var rib = mount(self,Vector3(8.13*s,2,-3))
		rib.rotation.z = -.235*s
		for i in 5:
			box(rib,Vector3(i*.43*s,0,0),Vector3(.412,8,1.2),"444e76" if i%2 else "171c38")
			box(rib,Vector3(i*.43*s,0,.61),Vector3(.062,7,.04),cyan if i==0 else "687295")
		var console = mount(self,Vector3(6.6*s,1.32,-2.36))
		console.rotation.y = -.38*s
		box(console,Vector3.ZERO,Vector3(2.28,1.3,.28),"151835")
		box(console,Vector3(0,0,.15),Vector3(2.13,1.15,.04),paint("083670",true))
		for j in 12:
			var bar = box(console,Vector3(.067*j*s,-.2,.19),Vector3(.042,.51,.04),orange if j%4==0 else cyan)
			engines.append(bar)
		var rotor = mount(console,Vector3(-.53*s,0,.21))
		rotors.append(rotor)
		halo(rotor,0,.373,.02,cyan).rotation.x = PI/2
		box(rotor,Vector3(0,.35,0),Vector3(.105,.105,.05),orange)
		shape(rotor,Vector3.ZERO,Vector3.ONE*.45,paint("4bdfff70",true))
		for j in 3:
			box(self,Vector3(s*(5.95+.19*j),.01,.84),Vector3(.082,.04,6),orange if j==1 else cyan)

func fly(t,warp):
	camera.position.z = 11-2.6*warp
	camera.fov = 36+warp*9
	cyan.albedo_color = Color("68faff").lerp(Color.WHITE,warp)
	for i in shuttles.size():
		shuttles[i].position.x = fmod(t*(1.55+i)+7+i*14,30)-15
	for r in rotors: r.rotation.z = t*.8
	for i in engines.size(): engines[i].scale.y = .31+.24*sin(i*3+t*4)+.44*warp
	for star in stars:
		star.scale.z = .07+warp*warp*19
		star.position.z = -17+fposmod(star.position.z+17+get_process_delta_time()*(.24+warp*32),12)
