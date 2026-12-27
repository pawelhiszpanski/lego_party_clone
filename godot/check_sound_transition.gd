extends SceneTree

func _initialize():
	var sound = preload("res://sound.gd").new()
	sound.muted = true
	var run = JSON.parse_string('{"phase":15,"countdown_ticks":0,"players":[{"id":0}],"run":{"runners":[{"stun":0,"boost":0,"jump":1}]}}')
	var pixel = JSON.parse_string('{"phase":16,"flight_ticks":20,"countdown_ticks":0,"players":[{"id":0}],"pixel":[{"board":3,"stage":0}]}')
	sound.update(run,.016)
	sound.update(pixel,.016)
	pixel.flight_ticks = 0
	sound.update(pixel,.016)
	var ok = typeof(sound.scores.get(0.0))==TYPE_FLOAT
	pixel.pixel[0].board = 7.0
	sound.update(pixel,.016)
	ok = ok and sound.scores.get(0.0)==7.0
	run.expand_ticks = 10
	sound.update(run,.016)
	run.expand_ticks = 0
	sound.update(run,.016)
	ok = ok and typeof(sound.scores.get(0.0))==TYPE_STRING
	print("Sound transitions passed: ",ok)
	sound.free()
	quit(0 if ok else 1)
