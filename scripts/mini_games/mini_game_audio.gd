class_name MiniGameAudio
extends RefCounted

static func play(parent: Node, stream: AudioStream) -> void:
	if stream == null:
		return
	var tree := parent.get_tree()
	if tree == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = "SFX"
	tree.root.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
