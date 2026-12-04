extends "res://addons/maaacks_game_template/base/nodes/opening/opening.gd"

var transition_started: bool = false

func _ready() -> void:
	var intro_video: VideoStreamPlayer = $IntroVideo
	var scene_loader_node = get_tree().root.get_node_or_null(^"SceneLoader")
	if scene_loader_node:
		scene_loader_node.load_scene(get_next_scene_path(), true)
	intro_video.finished.connect(_load_next_scene)
	intro_video.play()

func _load_next_scene() -> void:
	if transition_started:
		return
	transition_started = true
	if tween and tween.is_running():
		tween.kill()
	super._load_next_scene()

func _show_next_image(animated: bool = true) -> void:
	if next_image_index < %ImagesContainer.get_child_count():
		var logo: TextureRect = %ImagesContainer.get_child(next_image_index)
		logo.pivot_offset = logo.size * 0.5
		if animated:
			var logo_tween := create_tween()
			logo_tween.tween_property(
				logo,
				"scale",
				Vector2.ONE,
				fade_in_time + 0.35
			).from(Vector2(0.78, 0.78)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			logo.scale = Vector2.ONE
	await super._show_next_image(animated)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_load_next_scene()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed:
		_load_next_scene()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch and event.pressed:
		_load_next_scene()
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)

func _on_skip_pressed() -> void:
	_load_next_scene()
