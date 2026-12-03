class_name MiniGameAudio
extends RefCounted

static func play(parent: Node, stream: AudioStream) -> AudioStreamPlayer:
	if stream == null:
		return null
	var tree := parent.get_tree()
	if tree == null:
		return null
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = "SFX"
	tree.root.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return player

static func stop(player: AudioStreamPlayer) -> void:
	if not is_instance_valid(player):
		return
	player.stop()
	player.queue_free()
