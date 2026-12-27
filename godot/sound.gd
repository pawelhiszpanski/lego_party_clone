extends Node

signal cue_played(cue)
const LEVELS = {"lobby":-12,"victory":-5,"coin":-7,"hit":-3,"pass":-3,"blast":-4,"tick":-9,"go":-7,"crack":0}
var voices = {}
var previous = -1
var reset_pending = true
var count = 0
var scores = {}
var ball = Vector2.ZERO
var direction = Vector2.ZERO
var goals = 0
var polygon_hits = 0
var polygon_losses = 0
var holder = -1
var warning = false
var holes = 0
var celebrated = false
var muted = false
var music_gain = 0.

func _ready():
	for cue in LEVELS:
		var clip = AudioStreamWAV.load_from_file("res://audio/"+cue+".wav")
		if not clip: continue
		var player = AudioStreamPlayer.new()
		if cue=="lobby":
			clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
			clip.loop_end = clip.get_length()*clip.mix_rate
		add_child(player)
		player.stream = clip
		player.volume_db = LEVELS[cue]
		voices[cue] = player

func play(cue,pitch=1.):
	if muted or not voices.has(cue): return
	var voice = voices[cue]
	voice.pitch_scale = pitch
	voice.play()
	cue_played.emit(cue)

func silence(value):
	muted = value
	if muted:
		for voice in voices.values(): voice.stop()
		music_gain = 0.

func update(state,dt):
	var phase = int(state.phase) if state else 0
	var changed = phase!=previous
	if changed: reset_pending = true
	if changed and phase!=6 and voices.has("victory"): voices.victory.stop()
	if not muted and voices.has("lobby"):
		music_gain = move_toward(music_gain,1. if phase==0 else 0.,dt*1.6)
		voices.lobby.volume_db = LEVELS.lobby+linear_to_db(maxf(.0001,music_gain))
		if phase==0 and not voices.lobby.playing: play("lobby")
		if music_gain==0.: voices.lobby.stop()
	if state and (state.get("flight_ticks",0)>0 or state.get("expand_ticks",0)>0):
		# Transitions skip track(), sometimes for the entire countdown.
		reset_pending = true
		count = 0
	elif phase in [2,3,5,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24]:
		var next = ceili(state.countdown_ticks/60.)
		if next>0 and (changed or next!=count): play("tick")
		if next==0 and count>0 and not changed: play("go")
		count = next
		track(state,reset_pending or next>0)
		reset_pending = false
	elif phase==4 and changed:
		if previous==13: play("blast",1.2)
		elif previous==5: play("blast")
		elif previous==8: play("crack")
		elif previous==11: play("go")
		elif previous==3: play("go",1.14)
		elif previous==2: play("coin",1.2)
	elif phase==6:
		if changed: celebrated = false
		if not celebrated and state.match.completed and state.match.podium_ticks>=168:
			celebrated = true
			if state.match.podium_ticks<230: play("victory")
	previous = phase

# Keep scalar values because the demo mutates its state in place.
var racing = {}
var last_impact = -60
var last_pickup = -1
var sumo_hits = 0
func track(state,reset):
	if reset: scores.clear()
	match int(state.phase):
		18:
			if state.crown.owner!=scores.get("owner",-1): play("coin",1.3)
			scores["owner"] = state.crown.owner
			for s in state.crown.chasers:
				if s.dash==10 or s.air==38: play("pass")
		21:
			for p in state.players:
				var s = state.rocket.pilots[int(p.id)]
				if s.bump and not scores.get(p.id,0): play("hit")
				scores[p.id] = s.bump
		22:
			for p in state.players:
				var s = state.shop.buyers[int(p.id)]
				if s.cool>scores.get(p.id,0): play("coin" if s.hit>0 else "hit")
				scores[p.id] = s.cool
		23:
			for p in state.players:
				var s = state.rescue.ships[int(p.id)]
				if s.hold==60 and scores.get(p.id,0)!=60: play("coin")
				elif s.bump and not scores.get(str(p.id),0): play("hit")
				scores[str(p.id)] = s.bump
				scores[p.id] = s.hold
		24:
			for p in state.players:
				var s = state.alien.craft[int(p.id)]
				if s.flash>scores.get(p.id,0): play("coin",1.3)
				elif s.stun>scores.get(str(p.id),0): play("hit")
				scores[p.id] = s.flash
				scores[str(p.id)] = s.stun
		20:
			for p in state.players:
				var s = state.stack[int(p.id)]
				if s.cool>scores.get(p.id,0): play("blast" if s.hit<0 else ("coin" if s.hit==2 else "hit"),1.2)
				scores[p.id] = s.cool
		19:
			for p in state.players:
				var s = state.lava.climbers[int(p.id)]
				var level = -1 if s.dead else s.best
				if level!=scores.get(p.id,0): play("blast" if s.dead else ("coin" if int(level)%4==0 else "pass"))
				scores[p.id] = level
		17:
			var data = state.ice
			if data.mode!=scores.get("mode",0) and data.mode: play("pass" if data.mode==1 else "coin")
			if data.hits>scores.get("hits",0): play("hit",1.25)
			scores["hits"] = data.hits
			scores["mode"] = data.mode
		16:
			for p in state.players:
				var a = state.pixel[int(p.id)]
				var prior = scores.get(p.id,a.board)
				if prior!=a.board: play("coin" if a.board==0 and a.stage else "tick",1.3)
				scores[p.id] = a.board
		15:
			for p in state.players:
				var r = state.run.runners[p.id]
				var cue = "hit" if r.stun else ("coin" if r.boost else ("pass" if r.jump else ""))
				if cue and scores.get(p.id,"")!=cue: play(cue,1.25)
				scores[p.id] = cue
		14:
			for p in state.players:
				var prior = scores.get(p.id,p.score)
				if p.score>prior: play("coin",1.14)
				if p.score<prior: play("crack",1.3)
				if state.tower.builders[int(p.id)].stun==33: play("hit")
				scores[p.id] = p.score
		13:
			for rider in state.trails.riders:
				if not reset and rider.crash==state.trails.ticks and rider.crash: play("blast",1.3)
		12:
			for g in state.battle.guns:
				if not reset and g.beam==7: play("hit",1.65)
				if not reset and g.out==90: play("blast",1.35)
		11:
			if reset: last_impact = -60
			for p in state.players:
				var car = state.race.cars[int(p.id)]
				var prev = racing.get(p.id,[0,0,0,0])
				if not reset and car.item and not prev[2]: play("coin",1.25)
				elif not reset and (car.spin or car.slip or car.flash) and not prev[3]: play("hit",.65)
				elif not reset and car.boost and not prev[0]: play("pass",1.3)
				elif not reset and car.bump and not prev[1] and state.race.ticks-last_impact>20:
					play("hit",.82)
					last_impact = state.race.ticks
				racing[p.id] = [car.boost,car.bump,car.item,car.spin or car.slip or car.flash]
		10:
			if not reset and last_pickup>=0 and state.rush.pickup<0: play("coin",1.3)
			last_pickup = state.rush.pickup
		9:
			if not reset and state.sumo.hits!=sumo_hits: play("hit",.65)
			sumo_hits = state.sumo.hits
		2:
			for p in state.players:
				if p.score>scores.get(p.id,p.score): play("coin")
				scores[p.id] = p.score
		3:
			var pg = state.pong
			if pg.get("sides",[]).size()>2:
				if not reset and pg.losses!=polygon_losses: play("go",.78)
				elif not reset and pg.hits!=polygon_hits: play("hit")
				polygon_losses = pg.losses
				polygon_hits = pg.hits
				return
			var pos = Vector2(pg.bx,pg.by)
			var delta = pos-ball
			if reset or goals!=pg.s0+pg.s1:
				if not reset: play("go",1.14)
				direction = Vector2.ZERO
			else:
				if direction.x*delta.x<0: play("hit")
				elif direction.y*delta.y<0: play("hit",1.35)
				if delta.x: direction.x = delta.x
				if delta.y: direction.y = delta.y
			ball = pos
			goals = pg.s0+pg.s1
		5:
			if not reset and state.bomb.holder!=holder: play("pass")
			holder = state.bomb.holder
		8:
			var tiles = state.floor.tiles
			if not reset and not warning and tiles.contains("w"): play("tick",.8)
			if not reset and tiles.count("x")>holes: play("crack")
			warning = tiles.contains("w")
			holes = tiles.count("x")
