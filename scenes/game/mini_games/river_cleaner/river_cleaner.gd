extends Control

signal mini_game_finished(result: int, remaining_time: float, correct_actions: int, errors: int)
signal mini_game_closed

@export var activity_duration: float = 40.0
@export var target_count: int = 8
@export var max_errors: int = 3

const TARGET_TEXTURES: Array[Texture2D] = [
	preload("res://assets/art/Mini_Games/Asset/H_01.png"),
	preload("res://assets/art/Mini_Games/Asset/K_01.png"),
	preload("res://assets/art/Mini_Games/Asset/K_02.png"),
	preload("res://assets/art/Mini_Games/Asset/K_03.png"),
	preload("res://assets/art/Mini_Games/Asset/K_04.png"),
	preload("res://assets/art/Mini_Games/Asset/M_02_1.png"),
	preload("res://assets/art/Mini_Games/Asset/M_03_1.png"),
	preload("res://assets/art/Mini_Games/Asset/M_04.png"),
]
const DECOY_TEXTURE: Texture2D = preload("res://assets/art/Mini_Games/Asset/Stage_4_Limbah.png")
const BIN_TEXTURE: Texture2D = preload("res://assets/art/Mini_Games/Asset/Anorganik.png")
const ITEM_SOUNDS: Array[AudioStream] = [
	preload("res://assets/audio/sfx/leaf_pile_hit.wav"),
	preload("res://assets/audio/sfx/object_dropped_on_plastic_bag.wav"),
	preload("res://assets/audio/sfx/plastic_crunch.wav"),
	preload("res://assets/audio/sfx/paper_rustle.wav"),
	preload("res://assets/audio/sfx/plastic_crunch.wav"),
	preload("res://assets/audio/sfx/leaf_pile_hit.wav"),
	preload("res://assets/audio/sfx/leaf_pile_hit.wav"),
	preload("res://assets/audio/sfx/glass_bottle_clink.wav"),
]
const TICK_SOUND: AudioStream = preload("res://assets/audio/sfx/clock_ticking_short_02.wav")
const RUNNING_WATER_SOUND: AudioStream = preload("res://assets/audio/sfx/running_water.ogg")
const WIN_SOUND: AudioStream = preload("res://assets/audio/sfx/win.wav")
const FAIL_SOUND: AudioStream = preload("res://assets/audio/sfx/failed.wav")

@onready var timer_label: Label = %RiverTimerLabel
@onready var progress_label: Label = %RiverProgressLabel
@onready var error_label: Label = %RiverErrorLabel
@onready var river_layer: Control = %RiverLayer
@onready var collector: Control = %Collector
@onready var result_label: Label = %RiverResultLabel

var remaining_time: float
var caught_count: int = 0
var error_count: int = 0
var spawn_timer: float = 0.0
var finished: bool = false
var collector_positioned: bool = false
var last_countdown_second: int = -1

func _ready() -> void:
	remaining_time = activity_duration
	collector.texture = BIN_TEXTURE
	collector.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	collector.size = Vector2(92, 122)
	call_deferred("_position_collector")
	MiniGameAudio.play(self, RUNNING_WATER_SOUND)
	_update_hud()

func _process(delta: float) -> void:
	if finished:
		return
	if not collector_positioned:
		_position_collector()
	remaining_time = max(remaining_time - delta, 0.0)
	timer_label.text = "Mini-game time: %02d" % ceili(remaining_time)
	_play_countdown_tick()

	var movement: float = 0.0
	if Input.is_action_pressed("ui_left"):
		movement -= 1.0
	if Input.is_action_pressed("ui_right"):
		movement += 1.0
	collector.position.x = clamp(
		collector.position.x + movement * 420.0 * delta,
		0.0,
		max(0.0, river_layer.size.x - collector.size.x)
	)

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var local_mouse: Vector2 = river_layer.get_local_mouse_position()
		collector.position.x = clamp(
			local_mouse.x - collector.size.x * 0.5,
			0.0,
			max(0.0, river_layer.size.x - collector.size.x)
		)

	spawn_timer -= delta
	if spawn_timer <= 0.0:
		_spawn_waste()
		spawn_timer = 0.65

	_move_waste(delta)
	if remaining_time <= 0.0:
		_finish(false)
	_update_hud()

func _position_collector() -> void:
	if river_layer.size.x <= 0.0 or river_layer.size.y <= 0.0:
		return
	collector.position = Vector2(
		(river_layer.size.x - collector.size.x) * 0.5,
		river_layer.size.y - collector.size.y
	)
	collector_positioned = true

func _spawn_waste() -> void:
	var waste := TextureRect.new()
	waste.name = "Waste"
	waste.custom_minimum_size = Vector2(46, 46)
	waste.size = waste.custom_minimum_size
	waste.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	waste.mouse_filter = Control.MOUSE_FILTER_IGNORE
	waste.position = Vector2(
		randf_range(20.0, max(20.0, river_layer.size.x - waste.size.x - 20.0)),
		-waste.size.y
	)
	var is_target: bool = randf() < 0.8
	var texture_index: int = randi_range(0, TARGET_TEXTURES.size() - 1)
	waste.texture = TARGET_TEXTURES[texture_index] if is_target else DECOY_TEXTURE
	waste.set_meta("target", is_target)
	waste.set_meta("sound", ITEM_SOUNDS[texture_index])
	river_layer.add_child(waste)

func _move_waste(delta: float) -> void:
	for waste in river_layer.get_children():
		if not (waste is TextureRect or waste is ColorRect) or waste == collector:
			continue
		waste.position.y += 180.0 * delta
		var waste_rect := Rect2(waste.position, waste.size)
		var collector_rect := Rect2(collector.position, collector.size)
		if waste_rect.intersects(collector_rect):
			var is_target: bool = waste.get_meta("target", true)
			if is_target and waste.has_meta("sound"):
				MiniGameAudio.play(self, waste.get_meta("sound") as AudioStream)
			waste.queue_free()
			if is_target:
				caught_count += 1
				if caught_count >= target_count:
					_finish(true)
			else:
				error_count += 1
				if error_count >= max_errors:
					_finish(false)
		elif waste.position.y > river_layer.size.y:
			var is_target: bool = waste.get_meta("target", true)
			waste.queue_free()
			if is_target:
				error_count += 1
				if error_count >= max_errors:
					_finish(false)

func _update_hud() -> void:
	progress_label.text = "Caught: %d / %d" % [caught_count, target_count]
	error_label.text = "Errors: %d / %d" % [error_count, max_errors]

func _finish(success: bool) -> void:
	if finished:
		return
	finished = true
	MiniGameAudio.play(self, WIN_SOUND if success else FAIL_SOUND)
	var result: int = 0
	if success:
		var resolver: GDScript = load("res://scripts/scoring/score_resolver.gd")
		var activity = _create_activity_config()
		result = resolver.call("get_result", activity, true, remaining_time, error_count)
	result_label.text = "GREAT" if result == 1 else "AWESOME" if result == 2 else "FAILED"
	mini_game_finished.emit(result, remaining_time, caught_count, error_count)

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
	activity.awesome_max_errors = 1
	return activity

func _on_return_pressed() -> void:
	mini_game_closed.emit()
	queue_free()
