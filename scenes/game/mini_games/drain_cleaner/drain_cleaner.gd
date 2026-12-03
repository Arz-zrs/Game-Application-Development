extends Control

signal mini_game_finished(result: int, remaining_time: float, correct_actions: int, errors: int)
signal mini_game_closed

@export var activity_duration: float = 35.0
@export_range(1, 100, 1) var minimum_clog_count: int = 10
@export_range(1, 100, 1) var maximum_clog_count: int = 18

const CLOG_TEXTURES: Array[Texture2D] = [
	preload("res://assets/art/Mini_Games/Asset/K_01.png"),
	preload("res://assets/art/Mini_Games/Asset/K_02.png"),
	preload("res://assets/art/Mini_Games/Asset/K_03.png"),
	preload("res://assets/art/Mini_Games/Asset/K_04.png"),
	preload("res://assets/art/Mini_Games/Asset/M_01.png"),
	preload("res://assets/art/Mini_Games/Asset/M_04.png"),
]
const CLOG_SOUNDS: Array[AudioStream] = [
	preload("res://assets/audio/sfx/object_dropped_on_plastic_bag.wav"),
	preload("res://assets/audio/sfx/plastic_crunch.wav"),
	preload("res://assets/audio/sfx/paper_rustle.wav"),
	preload("res://assets/audio/sfx/plastic_crunch.wav"),
	preload("res://assets/audio/sfx/glass_bottle_clink.wav"),
	preload("res://assets/audio/sfx/glass_bottle_clink.wav"),
]
const TICK_SOUND: AudioStream = preload("res://assets/audio/sfx/clock_ticking_short_02.wav")
const WIN_SOUND: AudioStream = preload("res://assets/audio/sfx/win.wav")
const FAIL_SOUND: AudioStream = preload("res://assets/audio/sfx/failed.wav")

@onready var timer_label: Label = %DrainTimerLabel
@onready var progress_label: Label = %DrainProgressLabel
@onready var items_layer: Control = %DrainItems
@onready var result_label: Label = %DrainResultLabel

var remaining_time: float
var target_count: int = 0
var cleared_count: int = 0
var finished: bool = false
var last_countdown_second: int = -1

func _ready() -> void:
	remaining_time = activity_duration
	call_deferred("_spawn_clogs")
	_update_hud()

func _process(delta: float) -> void:
	if finished:
		return
	remaining_time = max(remaining_time - delta, 0.0)
	timer_label.text = "Mini-game time: %02d" % ceili(remaining_time)
	_play_countdown_tick()
	if remaining_time <= 0.0:
		_finish(false)

func _spawn_clogs() -> void:
	for child in items_layer.get_children():
		child.free()
	cleared_count = 0
	var lower_bound: int = maxi(minimum_clog_count, 1)
	var upper_bound: int = maxi(maximum_clog_count, lower_bound)
	target_count = randi_range(lower_bound, upper_bound)
	for index in range(target_count):
		var clog := TextureButton.new()
		var texture_index: int = index % CLOG_TEXTURES.size()
		clog.texture_normal = CLOG_TEXTURES[texture_index]
		clog.texture_hover = CLOG_TEXTURES[texture_index]
		clog.texture_pressed = CLOG_TEXTURES[texture_index]
		clog.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		clog.ignore_texture_size = true
		clog.custom_minimum_size = Vector2(46, 58)
		clog.size = clog.custom_minimum_size
		clog.position = Vector2(
			(items_layer.size.x - target_count * clog.size.x) * 0.5 + index * clog.size.x,
			(items_layer.size.y - clog.size.y) * 0.52
		)
		clog.tooltip_text = "Clear clog"
		clog.set_meta("sound", CLOG_SOUNDS[texture_index])
		clog.pressed.connect(_clear_clog.bind(clog))
		items_layer.add_child(clog)
	_update_hud()

func _clear_clog(clog: TextureButton) -> void:
	if finished:
		return
	MiniGameAudio.play(self, clog.get_meta("sound") as AudioStream)
	cleared_count += 1
	clog.disabled = true
	clog.hide()
	_update_hud()
	if cleared_count >= target_count:
		_finish(true)

func _update_hud() -> void:
	progress_label.text = "Cleared: %d / %d" % [cleared_count, target_count]

func _finish(success: bool) -> void:
	if finished:
		return
	finished = true
	MiniGameAudio.play(self, WIN_SOUND if success else FAIL_SOUND)
	var result: int = 0
	if success:
		var resolver: GDScript = load("res://scripts/scoring/score_resolver.gd")
		var activity = _create_activity_config()
		result = resolver.call("get_result", activity, true, remaining_time, 0)
	result_label.text = "GREAT" if result == 1 else "AWESOME" if result == 2 else "FAILED"
	mini_game_finished.emit(result, remaining_time, cleared_count, 0)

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
