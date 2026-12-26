extends "res://arena3d.gd"

var mallets = []
var rotors = []
var neon = paint("a4ff33",true)
var coral = paint("ff3257",true)
var dark = paint("121b3b")
var rings = []

func build(texture,environment):
	super.build(texture,environment)
	position.x = 1450
	lens.position = Vector3(0,23,14)
	lens.look_at(global_position,Vector3.UP)
	for actor in crew:
		actor.show_rewards = false
		actor.scale = Vector3.ONE*.79
		actor.badge.pixel_size = .011
		rings.append(halo(actor,.05,.48,.044,ice))

func arrow(parent,pos,dir,color):
	for side in [-1,1]:
		var bar = box(parent,pos+Vector3(0,0,side*.13),Vector3(.34,.042,.095),color)
		bar.rotation.y = side*dir*.8

func build_surface():
	for row in 3:
		var dir = -1 if row==1 else 1
		var track = mount(self,Vector3(0,0,(row-1)*3.8))
		box(track,Vector3.DOWN*.41,Vector3(15.8,.65,3.35),dark)
		box(track,Vector3.DOWN*.26,Vector3(15.84,.07,3.39),ice)
		for j in 16:
			box(track,Vector3((j-7.5)*.98,-.068,0),Vector3(.965,.136,3.16),"344c86" if j%2 else "304475")
			for side in [-1,1]:
				if (j<3 and (side<0 and row==2 or side>0 and row==1)) or (j>12 and (side>0 and row==0 or side<0 and row==1)): continue
				box(track,Vector3((j-7.5)*.98,.045,side*1.53),Vector3(.96,.11,.14),ice if j%3 else gold)
		for side in [-1,1]:
			for x in [-5.7,-3.15,2.1,2.7,5.1]:
				arrow(track,Vector3(x*dir,.024,side*.84),dir,ice)
		if row<2:
			var turn = mount(track,Vector3(6.4*dir,0,1.9))
			box(turn,Vector3.DOWN*.30,Vector3(2.84,.62,.66),steel)
			turn.rotation.y = -PI/2
			arrow(turn,Vector3(0,.05,0),1,gold)
		var pad = mount(track,Vector3(-1.96*dir,.025,-.76*dir))
		box(pad,Vector3.ZERO,Vector3(.99,.05,.77),dark)
		for j in 3: arrow(pad,Vector3((j-1)*.29,.05,0),dir,neon)
		var hub = mount(track,Vector3.LEFT*4*dir)
		box(hub,Vector3(0,1.09,-1.47),Vector3(.22,2.26,.24),steel)
		box(hub,Vector3(0,2.2,-.75),Vector3(.23,.18,1.64),gold)
		var arm = mount(hub,Vector3.UP*2.2)
		mallets.append(arm)
		box(arm,Vector3.DOWN*.82,Vector3(.11,1.64,.11),dark)
		var head = mount(arm,Vector3.DOWN*1.72)
		head.rotation.z = PI/2
		disc(head,0,.81,.82,"cd163f")
		for side in [-1,1]:
			disc(head,side*.34,.86,.12,coral)
			disc(head,side*.42,.57,.07,gold)
		var rotor = mount(track,Vector3.ZERO)
		rotors.append(rotor)
		disc(rotor,.02,2.88,.04,"152643")
		halo(rotor,.058,1.39,.035,neon)
		for j in 8:
			var rim = mount(rotor,Vector3.ZERO)
			rim.rotation.y = PI*j/4
			box(rim,Vector3(1.13,.061,0),Vector3(.42,.025,.11),steel)
		box(rotor,Vector3.UP*.25,Vector3(2.81,.26,.23),coral)
		disc(rotor,.27,.54,.43,gold)
		disc(rotor,.505,.31,.06,dark)
		var hurdle = mount(track,Vector3(3.84*dir,0,0))
		for j in 11:
			box(hurdle,Vector3(0,.28,(j-5)*.25),Vector3(.21,.32,.25),coral if j%2==0 else shine)
		for sign_ in [-1,1]: disc(mount(hurdle,Vector3(0,0,1.35*sign_)),.26,.31,.54,dark)
		if row!=1:
			var line = mount(track,Vector3(-6.4 if row==0 else 6.4,0,0))
			for j in 12:
				for k in 2:
					box(line,Vector3((k-.5)*.24,.015,(j-5.5)*.24),Vector3(.24,.028,.24),shine if (j+k)%2 else dark)
			for side in [-1,1]:
				var post = mount(line,Vector3(0,0,side*1.45))
				disc(post,.65,.14,1.3,steel)
				box(post,Vector3(.3,1.21,0),Vector3(.62,.39,.07),neon if row==0 else gold)

func play(state,dt,t):
	super.play(state,dt,t)
	var ticks = state.run.ticks
	for i in 3:
		mallets[i].rotation.x = -asin(1.04*sin(ticks*.058+i*2)/1.72)
		rotors[i].rotation.y = ticks*.044+i
	for p in state.players:
		var r = state.run.runners[p.id]
		var actor = crew[p.id]
		actor.position.y = 1.57*sin(PI*r.jump/44.)
		actor.body.rotation.z += .9*sin(r.stun*.28) if r.stun else 0.
		rings[p.id].visible = r.guard>0 or r.boost>0
		rings[p.id].material_override = neon if r.boost else ice
