extends "res://arena3d.gd"

var crown
var portals = []
var pads = []
var shields = []
var streaks = []
var violet = paint("aa5aff",true)
var sun = paint("ffce30",true)
var ruby = paint("ff285b",true)

func build(texture,environment):
	super.build(texture,environment)
	position.x = 2050
	deck_mesh.material_override = shader_mat(preload("res://court.gdshader"))
	crown = mount(self,Vector3.ZERO)
	disc(crown,0,.79,.19,"ff8d12")
	halo(crown,.1,.4,.052,sun)
	for k in 6:
		var arm = mount(crown,Vector3.ZERO)
		arm.rotation.y = TAU*k/6
		var point = box(arm,Vector3(0,.23,.35),Vector3(.32,.33,.09),sun)
		point.rotation.z = PI/4
		shape(arm,Vector3(0,.46,.35),Vector3.ONE*.122,shine)
		shape(arm,Vector3(0,.1,.445),Vector3.ONE*.11,ruby)
	for side in [-1,1]:
		var warp = mount(self,Vector3(6.46*side,.02,0))
		portals.append(warp)
		disc(warp,0,1.58,.08,"221446")
		halo(warp,.06,.77,.055,violet)
		for j in 3:
			var spin = mount(warp,Vector3.ZERO)
			spin.rotation.y = TAU*j/3
			box(spin,Vector3(.51,.095,0),Vector3(.15,.06,.57),ice).rotation.y = .6
		var pad = mount(self,Vector3(0,.04,4.2*side))
		pad.rotation.y = PI if side==-1 else 0
		pads.append(pad)
		disc(pad,.02,1.5,.15,"152442")
		halo(pad,.115,.72,.045,ice)
		for j in 2:
			for dir in [-1,1]:
				box(pad,Vector3(dir*.18,.13,j*.35-.13),Vector3(.47,.055,.12),ice).rotation.y = -dir*.63
		for end in [-1,1]:
			var pillar = mount(self,Vector3(side*3.1,0,end*2.5))
			disc(pillar,.07,1.96,.14,"171433")
			disc(pillar,.47,1.66,.82,"5b3995")
			disc(pillar,.87,1.72,.1,sun)
			disc(pillar,.97,1.52,.12,"24214d")
			halo(pillar,1.04,.46,.045,violet)
			box(pillar,Vector3.UP*1.07,Vector3(.48,.08,.48),sun).rotation.y = PI/4
	for actor in crew:
		actor.show_rewards = false
		shields.append(halo(actor,.23,.67,.046,sun))
		var bits = []
		for j in 8: bits.append(box(self,Vector3.ZERO,Vector3.ONE*.18,actor.ring_color))
		streaks.append(bits)

func play(state,dt,t):
	super.play(state,dt,t)
	var data = state.crown
	var owner = int(data.owner)
	for node in portals: node.rotation.y = t*2.8
	for pad in pads: pad.position.y = .05+.038*sin(t*5)
	for i in 4:
		var actor = crew[i]
		var s = data.chasers[i]
		actor.position.y = 2.25*sin(PI*s.air/38.)
		actor.body.rotation.x = -TAU*s.air/38. if s.air else (-.65 if s.dash else 0.)
		actor.badge.position.y = (2.18 if owner==i else 1.54)+(.60 if actor.hat!="none" else 0.)
		shields[i].visible = i==owner and data.shield>0
		shields[i].position.y = .35+.26*sin(t*9)
		if s.gate>=48: actor.position = place(state.players.filter(func(p): return p.id==i).front()) if actor.visible else Vector3.ZERO
		for j in range(7,-1,-1):
			var bit = streaks[i][j]
			bit.visible = actor.visible and s.dash>0
			bit.position = streaks[i][j-1].position if j and s.dash else actor.position+Vector3.UP*.43
			bit.scale = Vector3.ONE*(.28-.028*j)
	crown.position = Vector3(0,.6+.12*sin(t*3),0) if owner<0 else crew[owner].position+Vector3.UP*(2.01 if crew[owner].hat!="none" else 1.41)
	crown.rotation.y = t*1.7
