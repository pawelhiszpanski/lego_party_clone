extends "res://parts.gd"

const WHITE = "fff4e3"
const DARK = "17182f"
const GOLD = "ffbe33"
const RED = "f42346"
var style
var moving = []
var clock = 0.

func taper(parent,at,bottom,top,h,color):
	var n = MeshInstance3D.new()
	var m = CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = h
	m.radial_segments = 24
	n.mesh = m
	n.material_override = paint(color)
	parent.add_child(n)
	n.position = at
	return n

func build(id,suit):
	style = id
	position.y = .61
	match style:
		"cap","propeller":
			shape(self,Vector3.ZERO,Vector3(1.48,.85,1.42),"243677")
			shape(self,Vector3(0,.01,.58),Vector3(1.38,.11,1.04),suit)
			shape(self,Vector3(0,.19,.63),Vector3(.32,.29,.07),WHITE)
			box(self,Vector3(0,.19,.67),Vector3(.14,.14,.04),suit).rotation.z = PI/4
			disc(self,.43,.16,.09,GOLD)
			if id=="cap": rotation.y = -.25
			else:
				disc(self,.52,.06,.2,DARK)
				var rotor = mount(self,Vector3.UP*.64)
				moving.append(rotor)
				for s in [-1,1]:
					shape(rotor,Vector3(.35*s,0,0),Vector3(.8,.09,.22),RED if s<0 else "27dcff")
				shape(rotor,Vector3.ZERO,Vector3.ONE*.2,GOLD)
		"top","cowboy","wizard":
			var cloth = {"top":DARK,"cowboy":"b25a2e","wizard":"5622bd"}[id]
			disc(self,.03,1.84,.09,cloth)
			if id=="wizard":
				taper(self,Vector3.UP*.42,.65,.13,.8,cloth)
				taper(self,Vector3(.09,.89,0),.16,0,.4,cloth).rotation.z = -.93
				shape(self,Vector3(.26,1.,0),Vector3.ONE*.16,GOLD)
				for i in 5:
					var star = mount(self,Vector3.ZERO)
					star.rotation.y = TAU*i/5
					var h = .32+.17*(i%2)
					for a in [0.,PI/2]:
						shape(star,Vector3(0,h,.68-h*.64),Vector3(.065,.21,.08),GOLD).rotation.z = a
			elif id=="cowboy":
				taper(self,Vector3.UP*.31,.64,.5,.5,cloth)
				for s in [-1,1]:
					shape(self,Vector3(.86*s,.14,0),Vector3(.54,.12,1.25),cloth).rotation.z = s*.5
			else:
				taper(self,Vector3.UP*.42,.55,.65,.78,cloth)
				disc(self,.83,1.34,.075,DARK)
			disc(self,.18,1.27,.15,"913333" if id=="cowboy" else (GOLD if id=="wizard" else "df2452"))
			box(self,Vector3(0,.18,.64),Vector3(.18,.18,.05),GOLD).rotation.z = PI/4
		"army":
			shape(self,Vector3(0,-.08,0),Vector3(1.81,1.05,1.74),"586841")
			disc(self,-.11,1.85,.1,"293730")
			disc(self,.06,1.76,.14,"354832")
			for s in [-1,1]:
				box(self,Vector3(s*.23,.07,.87),Vector3(.11,.18,.06),"d8df86")
		"crown":
			disc(self,.16,1.27,.26,GOLD)
			halo(self,.06,.63,.055,paint("ff8a17"))
			for i in 8:
				var point = mount(self,Vector3.ZERO)
				point.rotation.y = TAU*i/8
				taper(point,Vector3(0,.41,.53),.24,.04,.39,GOLD).rotation.x = .27
				shape(point,Vector3(0,.61,.59),Vector3.ONE*.12,WHITE)
				shape(point,Vector3(0,.19,.64),Vector3(.16,.18,.09),RED if i%2==0 else "08caff","rock")
		"santa":
			taper(self,Vector3(.09,.32,0),.63,.19,.67,RED).rotation.z = -.32
			taper(self,Vector3(.42,.56,0),.21,.06,.54,RED).rotation.z = -1.97
			for i in 14:
				shape(self,Vector3(.62*sin(i*TAU/14),.04,.62*cos(i*TAU/14)),Vector3(.38,.27,.38),WHITE)
			moving.append(shape(self,Vector3(.68,.42,0),Vector3.ONE*.36,WHITE))
		"cat","bunny","horns":
			for s in [-1,1]:
				var ear = mount(self,Vector3(.49*s,-.09,0))
				moving.append(ear)
				if id=="bunny":
					shape(ear,Vector3.UP*.45,Vector3(.37,1.19,.32),WHITE)
					shape(ear,Vector3(0,.46,.115),Vector3(.21,.89,.12),"ff749f")
				elif id=="cat":
					taper(ear,Vector3.UP*.24,.34,.03,.64,DARK).scale.z = .63
					taper(ear,Vector3(0,.22,.115),.21,.01,.41,"ff74aa").scale.z = .49
				else:
					taper(ear,Vector3.UP*.16,.23,.15,.41,RED)
					taper(ear,Vector3(-s*.09,.51,0),.16,0,.43,RED).rotation.z = s*.52
		"halo":
			moving.append(halo(self,.48,.64,.062,paint("fff476",true)))
		"pirate":
			shape(self,Vector3.UP*.24,Vector3(1.48,.96,1.23),DARK)
			for s in [-1,1]:
				var wing = mount(self,Vector3(.55*s,.2,.39))
				wing.rotation.z = s*.27
				shape(wing,Vector3.ZERO,Vector3(1.19,.44,.47),DARK)
				shape(wing,Vector3.UP*.17,Vector3(1.18,.08,.37),GOLD)
			shape(self,Vector3(0,.39,.63),Vector3(.4,.36,.15),WHITE)
			box(self,Vector3(0,.24,.63),Vector3(.23,.13,.11),WHITE)
			for s in [-1,1]:
				shape(self,Vector3(.08*s,.39,.7),Vector3(.1,.11,.05),DARK)
		"sprout":
			var stem = mount(self,Vector3.UP*.1)
			moving.append(stem)
			disc(stem,.22,.074,.51,"57ad22")
			for s in [-1,1]:
				shape(stem,Vector3(.27*s,.53,0),Vector3(.7,.19,.39),"9bef24" if s<0 else "2cdc6a").rotation.z = s*.48
	set_process(not moving.is_empty())

func _process(dt):
	if not is_visible_in_tree(): return
	clock += dt
	var wave = sin(clock*3.6)
	match style:
		"propeller": moving[0].rotation.y += dt*11
		"halo":
			moving[0].position.y = .49+.065*wave
			moving[0].rotation.z = .1*sin(clock*1.9)
		"sprout": moving[0].rotation.z = .19*wave
		"santa": moving[0].position.y = .42+.05*wave
		"cat","bunny","horns":
			for i in 2:
				var flick = pow(maxf(0.,sin(clock*2.7+i)),12)
				moving[i].rotation.z = (1-2*i)*(.27+(.22*flick if style!="horns" else .035*wave))
