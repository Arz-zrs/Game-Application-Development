extends Control

signal mini_game_finished(result: int, remaining_time: float, correct_actions: int, errors: int)
signal mini_game_closed

@export var activity_duration: float = 35.0
@export_range(1, 100, 1) var minimum_trash_count: int = 8
@export_range(1, 100, 1) var maximum_trash_count: int = 14

const TRASH_TEXTURES: Array[Texture2D] = [
	preload("res://assets/art/Mini_Games/Asset/H_01.png"),
	preload("res://assets/art/Mini_Games/Asset/K_01.png"),
	preload("res://assets/art/Mini_Games/Asset/K_02.png"),
	preload("res://assets/art/Mini_Games/Asset/K_03.png"),
	preload("res://assets/art/Mini_Games/Asset/K_04.png"),
	preload("res://assets/art/Mini_Games/Asset/M_01.png"),
	preload("res://assets/art/Mini_Games/Asset/M_02.png"),
	preload("res://assets/art/Mini_Games/Asset/M_02_1.png"),
	preload("res://assets/art/Mini_Games/Asset/M_03.png"),
	preload("res://assets/art/Mini_Games/Asset/M_03_1.png"),
	preload("res://assets/art/Mini_Games/Asset/M_04.png"),
	preload("res://assets/art/Mini_Games/Asset/M_04_1.png"),
]
const ITEM_SOUNDS: Array[AudioStream] = [
	preload("res://assets/audio/sfx/leaf_pile_hit.wav"),
	preload("res://assets/audio/sfx/object_dropped_on_plastic_bag.wav"),
	preload("res://assets/audio/sfx/plastic_crunch.wav"),
	preload("res://assets/audio/sfx/paper_rustle.wav"),
	preload("res://assets/audio/sfx/plastic_crunch.wav"),
	preload("res://assets/audio/sfx/glass_bottle_clink.wav"),
	preload("res://assets/audio/sfx/plastic_crunch.wav"),
	preload("res://assets/audio/sfx/leaf_pile_hit.wav"),
	preload("res://assets/audio/sfx/paper_rustle.wav"),
	preload("res://assets/audio/sfx/leaf_pile_hit.wav"),
	preload("res://assets/audio/sfx/glass_bottle_clink.wav"),
	preload("res://assets/audio/sfx/leaf_pile_hit.wav"),
]
const ORGANIC_BIN: Texture2D = preload("res://assets/art/Mini_Games/Asset/Organik.png")
const INORGANIC_BIN: Texture2D = preload("res://assets/art/Mini_Games/Asset/Anorganik.png")
const HAZARDOUS_BIN: Texture2D = preload("res://assets/art/Mini_Games/Asset/Berbahaya.png")
const TICK_SOUND: AudioStream = preload("res://assets/audio/sfx/clock_ticking_short_02.wav")
const WIN_SOUND: AudioStream = preload("res://assets/audio/sfx/win.wav")
const FAIL_SOUND: AudioStream = preload("res://assets/audio/sfx/failed.wav")

@onready var timer_label: Label = %TimerLabel
@onready var progress_label: Label = %ProgressLabel
@onready var items_layer: Control = %ItemsLayer
@onready var result_label: Label = %ResultLabel

var remaining_time: float
var target_count: int = 0
var collected_count: int = 0
var finished: bool = false
var last_countdown_second: int = -1

func _ready() -> void:
	remaining_time = activity_duration
	collected_count = 0
	result_label.text = ""
	_add_ground_bins()
	call_deferred("_spawn_trash_items")
	_update_progress()

func _process(delta: float) -> void:
	if finished:
		return
	remaining_time = max(remaining_time - delta, 0.0)
	timer_label.text = "Mini-game time: %02d" % ceili(remaining_time)
	_play_countdown_tick()
	if remaining_time <= 0.0:
		_finish(false)

func _add_ground_bins() -> void:
	var background: TextureRect = get_node("Background")
	var viewport_size: Vector2 = get_viewport_rect().size
	var bin_size := Vector2(viewport_size.x * 0.115, viewport_size.y * 0.24)
	var textures: Array[Texture2D] = [ORGANIC_BIN, INORGANIC_BIN, HAZARDOUS_BIN]
	for index in range(textures.size()):
		var bin := TextureRect.new()
		bin.texture = textures[index]
		bin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bin.size = bin_size
		bin.position = Vector2(
			viewport_size.x * (0.25 + 0.25 * index) - bin_size.x * 0.5,
			viewport_size.y - bin_size.y * 0.8
		)
		background.add_child(bin)

func _spawn_trash_items() -> void:
	for child in items_layer.get_children():
		child.free()
	collected_count = 0
	var lower_bound: int = maxi(minimum_trash_count, 1)
	var upper_bound: int = maxi(maximum_trash_count, lower_bound)
	target_count = randi_range(lower_bound, upper_bound)
	var columns: int = ceili(sqrt(float(target_count)))
	var rows: int = ceili(float(target_count) / float(columns))
	var viewport_size: Vector2 = get_viewport_rect().size
	var field := Rect2(
		Vector2(viewport_size.x * 0.06, viewport_size.y * 0.4),
		Vector2(viewport_size.x * 0.88, viewport_size.y * 0.32)
	)
	var slots: Array[Vector2i] = []
	for row in range(rows):
		for column in range(columns):
			slots.append(Vector2i(column, row))
	slots.shuffle()
	for index in range(target_count):
		var item := TextureButton.new()
		var texture_index: int = randi_range(0, TRASH_TEXTURES.size() - 1)
		item.texture_normal = TRASH_TEXTURES[texture_index]
		item.texture_hover = TRASH_TEXTURES[texture_index]
		item.texture_pressed = TRASH_TEXTURES[texture_index]
		item.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		item.ignore_texture_size = true
		item.custom_minimum_size = Vector2(68, 68)
		item.size = item.custom_minimum_size
		item.set_meta("sound", ITEM_SOUNDS[texture_index])
		var slot: Vector2i = slots[index]
		var cell_size := Vector2(field.size.x / columns, field.size.y / rows)
		var spawn_position := field.position + Vector2(
			(slot.x + randf_range(0.2, 0.8)) * cell_size.x,
			(slot.y + randf_range(0.2, 0.8)) * cell_size.y
		)
		item.position = spawn_position - items_layer.global_position - item.size * 0.5
		item.pressed.connect(_collect_item.bind(item))
		items_layer.add_child(item)
	_update_progress()

func _collect_item(item: TextureButton) -> void:
	if finished:
		return
	MiniGameAudio.play(self, item.get_meta("sound") as AudioStream)
	collected_count += 1
	item.disabled = true
	item.hide()
	_update_progress()
	if collected_count >= target_count:
		_finish(true)

func _update_progress() -> void:
	progress_label.text = "Collected: %d / %d" % [collected_count, target_count]

func _finish(success: bool) -> void:
	if finished:
		return
	finished = true
	MiniGameAudio.play(self, WIN_SOUND if success else FAIL_SOUND)
	var result: int = 0
	if success:
		var resolver: GDScript = load("res://scripts/scoring/score_resolver.gd")
		result = resolver.call(
			"get_result",
			_create_activity_config(),
			true,
			remaining_time,
			0
		)
	result_label.text = "GREAT" if result == 1 else "AWESOME" if result == 2 else "FAILED"
	mini_game_finished.emit(result, remaining_time, collected_count, 0)

func _play_countdown_tick() -> void:
	var seconds_left: int = ceili(remaining_time)
	if seconds_left > 0 and seconds_left <= 5 and seconds_left != last_countdown_second:
		last_countdown_second = seconds_left
		MiniGameAudio.play(self, TICK_SOUND)

func _create_activity_config() -> Resource:
	var script: GDScript = load("res://scripts/stage/activity_config.gd")
	var activity = script.new()
	activity.great_points = 100
	activity.awesome_points = 150
	activity.awesome_remaining_time = 10.0
	activity.awesome_max_errors = 0
	return activity

func _on_return_pressed() -> void:
	mini_game_closed.emit()
	queue_free()
