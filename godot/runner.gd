extends "res://astronaut.gd"

var stride = 0.
var running = 0.
var heading = 0.
var show_rewards = true
var score = 0
var reward = 0.
var ring_color = paint("ffffff",true)
var sparks = []
var points = Label3D.new()
var badge = Label3D.new()
var label_shift = 0.

func _ready():
	build_suit()
	body.scale = Vector3.ONE*.505
	var shade = shader_mat(preload("res://bloom.gdshader"))
	shade.set_shader_parameter("tint",Color("010418fa"))
	shape(self,Vector3(.06,.018,.08),Vector3(1.67,1.31,1),shade,"plane").rotation.x = -PI/2
	halo(self,.031,.51,.024,ring_color)
	for i in 12:
		sparks.append(box(self,Vector3.ZERO,Vector3.ONE*.075,paint("ffda66" if i%2 else "fffadb",true)))
	for tag in [points,badge]:
		add_child(tag)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.font_size = 48
		tag.outline_size = 15
		tag.outline_modulate = Color("061331")
		tag.pixel_size = .007
	badge.position = Vector3(0,1.54,-.42)
	points.modulate = Color("ffe16d")
	points.pixel_size = .011

func enter(p,target):
	visible = true
	position = target
	score = p.score
	heading = 0.
	running = 0.
	reward = 0.
	customize(p)
	badge.position.y = 1.54 if hat=="none" else 2.06
	ring_color.albedo_color = tint.lightened(.3)
	badge.modulate = tint.lightened(.5)
	badge.text = str(int(p.id)+1)

func follow(p,target,dt,t):
	var move = target-position
	# Smooth the 20 Hz controller steps without extrapolating beyond the server.
	var step = move*(1.-exp(-dt*26.))
	position += step
	var speed = step.length()/maxf(dt,.001)
	running = lerpf(running,smoothstep(.15,2.1,speed),1.-exp(-dt*18.))
	if speed>.3: heading = atan2(move.x,move.z)
	elif running<.04: heading = 0.
	stride += step.length()*6.2
	var swing = sin(stride)*running
	body.rotation.y = lerp_angle(body.rotation.y,heading,1.-exp(-dt*15.))
	body.rotation.z = .065*swing
	body.position.y = .024+.092*abs(swing)+.009*sin(t*4+p.id)
	head.rotation.x = -.52+.05*cos(stride*2)*running
	blink_eyes(t+p.id*.84)
	for i in 2:
		var side = i*2-1
		boots[i].position.z = side*swing*.29
		boots[i].position.y = maxf(0.,side*cos(stride))*.19*running
		arms[i].rotation.x = side*swing*.98
		arms[i].rotation.z = side*(.32+.19*running)
	if show_rewards and p.score>score:
		reward = .69
		points.text = "+%d"%(p.score-score)
	score = p.score
	reward = maxf(0.,reward-dt)
	var progress = 1.-reward/.69
	points.visible = reward>0
	badge.visible = not points.visible
	points.position = Vector3(label_shift,1.49+.84*progress,-.45)
	badge.position.x = label_shift
	points.modulate.a = 1.-smoothstep(.59,1.,progress)
	for i in sparks.size():
		var bit = sparks[i]
		bit.visible = reward>0
		if not bit.visible: continue
		var angle = TAU*i/sparks.size()
		bit.position = Vector3(sin(angle),0,cos(angle))*(.29+progress*.85)
		bit.position.y = .21+progress*(4.+i%3)-4.*progress*progress
		bit.rotation = Vector3(angle,progress*7,angle+progress*5)
		bit.scale = Vector3(.082,.154,.082)*(1.-progress)

func celebrate(seconds):
	var bounce = abs(sin(seconds*5.))
	body.rotation.y = 0
	body.position.y = .04+.51*bounce
	arms[0].rotation.z = -2.04-.37*bounce
	arms[1].rotation.z = 2.04+.37*bounce
	badge.visible = false
