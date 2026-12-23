extends "res://parts.gd"

const Suit = preload("res://astronaut.gd")
const MEDALS = ["ffca46","bbecff","ff9561"]
const HEIGHT = [3.18,2.66,2.2]
var lens = Camera3D.new()
var stands = []
var ribbons = []
var gold = paint("ffb619",true)
var pearl = paint("fff1a0",true)
var navy = paint("18264a")
var time = 0.

func build(texture,environment):
	position.x = 600
	add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 10.
	lens.environment = environment
	lens.position = Vector3(0,6.6,22)
	lens.look_at(global_position+Vector3.UP*3.5,Vector3.UP)
	var sky = paint("9579cb",true)
	sky.albedo_texture = texture
	shape(lens,Vector3(0,0,-45),Vector3(20,12,1),sky,"plane")
	disc(self,-.32,17.,.62,navy)
	for r in [7.6,8.05,8.44]:
		halo(self,0,r,.032,gold if r==8.05 else paint("709bff",true))
	var arch = mount(self,Vector3(0,.35,-3))
	arch.rotation.x = PI/2
	for r in [5.65,5.8,7.3]:
		halo(arch,0,r,.024,pearl if r==5.8 else paint("8b7ae8",true))
	for i in 41:
		var a = PI*i/40.
		var star = box(arch,Vector3(cos(a),0,-sin(a))*7.,Vector3(.09,.08,.28 if i%5==0 else .09),gold)
		star.rotation.y = a+PI/2
	var palette = [gold,pearl,paint("ff5689",true),paint("55faff",true),paint("ab76ff",true)]
	for i in 132:
		ribbons.append(box(self,Vector3.ZERO,Vector3(.08,.2,.025),palette[i%5]))
	visible = false

func crown(parent):
	var base = mount(parent,Vector3.UP*3.15)
	disc(base,0,.92,.19,"ff920d")
	halo(base,-.08,.46,.046,pearl)
	for i in 8:
		var tooth = mount(base,Vector3.ZERO)
		tooth.rotation.y = i*PI/4
		var h = .46 if i%2==0 else .31
		var point = box(tooth,Vector3(0,h*.4,.43),Vector3(.26,h,.12),gold)
		point.rotation.x = .33
		shape(tooth,Vector3(0,h*.9,.51),Vector3.ONE*.15,pearl)
	shape(base,Vector3(0,.045,.48),Vector3(.17,.21,.12),paint("ff3563",true))

func prepare(rows):
	var finalists = rows.filter(func(p): return p.rank<=3)
	# Put joint champions together in the middle, with runners-up on either side.
	var champions = finalists.filter(func(p): return p.rank==1)
	var others = finalists.slice(champions.size())
	var left = ceili(others.size()*.5)
	finalists = others.slice(0,left).duplicate()
	finalists.append_array(champions)
	finalists.append_array(others.slice(left))
	var gap = 4. if finalists.size()==4 else 4.8
	for i in finalists.size():
		var p = finalists[i]
		var rank = int(p.rank)
		var stage = mount(self,Vector3((i-(finalists.size()-1)*.5)*gap,0,0))
		var trim = paint(MEDALS[rank-1],true)
		var d = gap-.32
		var h = HEIGHT[rank-1]
		disc(stage,-h*.5,d,h,navy)
		disc(stage,-.16,d+.08,.19,trim)
		disc(stage,-.03,d+.13,.12,"46568a")
		halo(stage,.04,d*.45,.04,trim)
		disc(stage,-h+.09,d+.06,.13,trim)
		var actor = Suit.new()
		disc(stage,.038,1.32,.014,paint("1b2556",true)).scale.z = .81
		stage.add_child(actor)
		actor.build_suit()
		actor.customize(p)
		actor.body.position.y = .053
		actor.rotation.y = -stage.position.x*.054
		if rank==1: crown(actor)
		stands.append({"stage":stage,"actor":actor,"rank":rank,"id":p.id,"diameter":d})

func play(state,dt,_t):
	if stands.is_empty(): prepare(state.match.standings)
	# Follow the server clock, smoothing the gaps between packets.
	var stamp = state.match.podium_ticks/60.
	time = clampf(time+dt,stamp,stamp+.08)
	for s in stands:
		var u = time-(3-s.rank)*1.04
		s.stage.visible = u>=0.
		if u<0: continue
		var rise = smoothstep(0.,.78,u)
		s.stage.position.y = lerpf(-3.9,HEIGHT[s.rank-1],rise)
		var actor = s.actor
		var beat = u*5+s.id
		actor.blink_eyes(beat*.27)
		actor.head.rotation.z = .1*sin(beat)
		var jump = maxf(0.,sin((u-.75)*5.))
		actor.position.y = (.29 if s.rank==1 else .13)*jump*rise
		for i in 2:
			var lift = 2.12 if s.rank==1 or i==0 else .5
			actor.arms[i].rotation.z = (2*i-1)*(.35+rise*(lift-.35+.23*sin(beat)))
	for i in ribbons.size():
		var piece = ribbons[i]
		var u = time-2.74-fmod(i*.137,1.3)
		piece.visible = u>0
		if u<=0: continue
		var x = fmod(i*7.37,17.)-8.5
		piece.position = Vector3(x+.42*sin(u*3+i),9.-fmod(u*(2.2+i%4*.43),10.),-1.6 if absf(x)<6. else 2.)
		piece.rotation = Vector3(u*4+i,u*2,u*3+i)

func leave():
	for s in stands: s.stage.queue_free()
	stands.clear()
	time = 0.
