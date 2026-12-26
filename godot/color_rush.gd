extends "res://arena3d.gd"

var tiles = []
var palette = {}
var boosts = []
var old = ""
var pulses = {}
var auras = []

func build(texture,environment):
	super.build(texture,environment)
	position.x = 900
	deck_mesh.visible = false
	for actor in crew:
		actor.show_rewards = false
		auras.append(halo(self,.07,.63,.038,ice))
	for name_ in Runner.COLORS:
		palette[name_] = paint(Color(Runner.COLORS[name_]).darkened(.13),true)
	palette["."] = paint("27345a",true)
	for i in 192:
		tiles.append(box(self,cell_pos(i)-Vector3.UP*.075,Vector3(.961,.15,.961),palette["."]))
	for kind in 2:
		var root = mount(self,Vector3.ZERO)
		boosts.append(root)
		var mat = gold if kind==0 else paint("ff54d7",true)
		halo(root,.05,.49,.038,mat)
		var icon = mount(root,Vector3.UP*.5)
		disc(icon,0,.98,.15,"141a3b")
		halo(icon,.09,.46,.035,mat)
		if kind==0:
			for z in [-.12,.12]:
				for side in [-1,1]:
					box(icon,Vector3(.115*side,.1,z),Vector3(.32,.048,.095),shine).rotation.y = -side*.56
		else:
			for j in 2:
				box(icon,Vector3.UP*.11,Vector3(.65,.06,.18),mat).rotation.y = j*PI/2

func cell_pos(i):
	return Vector3(i%16-7.5,0,int(i/16)-5.5)

func play(state,dt,t):
	super.play(state,dt,t)
	var r = state.rush
	if old!=r.cells:
		var colors = {".":palette["."]}
		for row in state.match.standings: colors[str(int(row.id))] = palette[row.color]
		for i in 192:
			if old!="" and r.cells[i]==old[i]: continue
			tiles[i].material_override = colors.get(r.cells[i],palette["."])
			if old!="": pulses[i] = t
		old = r.cells
	for i in pulses.keys():
		var age = minf(1.,(t-pulses[i])*4.)
		tiles[i].position.y = -.075+.095*sin(PI*age)
		if age>=1.: pulses.erase(i)
	for kind in 2:
		var item = boosts[kind]
		item.visible = state.phase==10 and r.pickup>=0 and kind==int(r.kind<0)
		if item.visible:
			item.position = cell_pos(int(r.pickup))
			item.get_child(1).position.y = .54+.095*sin(t*5)
			item.get_child(1).rotation.x = .55
	for i in 4:
		var aura = auras[i]
		aura.visible = crew[i].visible and r.boost[i]!=0 and state.phase==10
		if aura.visible:
			aura.position = crew[i].position+Vector3.UP*.14
			aura.material_override = boosts[int(r.boost[i]<0)].get_child(0).material_override
			aura.scale = Vector3.ONE*(1.12+.09*sin(t*9))

func leave():
	super.leave()
	old = ""
	for i in pulses: tiles[i].position.y = -.075
	pulses.clear()
