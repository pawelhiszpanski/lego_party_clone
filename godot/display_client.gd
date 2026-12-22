extends Node

signal snapshot(state)
signal offline

var peer = StreamPeerTCP.new()
var buffer = PackedByteArray()
var retry_at = 0
var received_at = -4000
var online = false

func _process(_delta):
	var now = Time.get_ticks_msec()
	peer.poll()
	if now - received_at > 3000:
		if online:
			online = false
			offline.emit()
		if now >= retry_at:
			peer.disconnect_from_host()
			peer = StreamPeerTCP.new()
			peer.connect_to_host("127.0.0.1",6000)
			buffer.clear()
			retry_at = now + 1500
	if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED: return
	var n = peer.get_available_bytes()
	if n <= 0: return
	var data = peer.get_data(n)
	if data[0] != OK: return
	# Keep incomplete UTF-8 bytes and consume only the latest full frame.
	buffer.append_array(data[1])
	var end = buffer.rfind(10)
	if end < 0: return
	var line = buffer.slice(buffer.rfind(10,end-1)+1,end).get_string_from_utf8()
	buffer = buffer.slice(end+1)
	if line.begins_with("STATE:"):
		var state = JSON.parse_string(line.substr(6))
		if state:
			online = true
			received_at = now
			snapshot.emit(state)
