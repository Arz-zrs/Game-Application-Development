extends Control

signal mini_game_finished(result: int, remaining_time: float, correct_actions: int, errors: int)
signal mini_game_closed

@export var activity_duration: float = 40.0
@export var max_errors: int = 3

const ORGANIC: int = 0
const INORGANIC: int = 1
const HAZARDOUS: int = 2
const ITEM_TEXTURES: Array[Texture2D] = [
	preload("res://assets/art/Mini_Games/Asset/H_01.png"),
	preload("res://assets/art/Mini_Games/Asset/K_01.png"),
	preload("res://assets/art/Mini_Games/Asset/K_02.png"),
	preload("res://assets/art/Mini_Games/Asset/K_03.png"),
	preload("res://assets/art/Mini_Games/Asset/M_02_1.png"),
	preload("res://assets/art/Mini_Games/Asset/M_01.png"),
	preload("res://assets/art/Mini_Games/Asset/M_03_1.png"),
	preload("res://assets/art/Mini_Games/Asset/M_04.png"),
]
const ITEM_CATEGORIES: Array[int] = [
	ORGANIC,
	INORGANIC,
	INORGANIC,
	INORGANIC,
	ORGANIC,
	HAZARDOUS,
	ORGANIC,
	INORGANIC,
]
const ITEM_SOUNDS: Array[AudioStream] = [
	preload("res://assets/audio/sfx/leaf_pile_hit.wav"),
	preload("res://assets/audio/sfx/object_dropped_on_plastic_bag.wav"),
	preload("res://assets/audio/sfx/plastic_crunch.wav"),
	preload("res://assets/audio/sfx/paper_rustle.wav"),
	preload("res://assets/audio/sfx/leaf_pile_hit.wav"),
	preload("res://assets/audio/sfx/glass_bottle_clink.wav"),
	preload("res://assets/audio/sfx/leaf_pile_hit.wav"),
	preload("res://assets/audio/sfx/glass_bottle_clink.wav"),
]
const TICK_SOUND: AudioStream = preload("res://assets/audio/sfx/clock_ticking_short_02.wav")
const WIN_SOUND: AudioStream = preload("res://assets/audio/sfx/win.wav")
const FAIL_SOUND: AudioStream = preload("res://assets/audio/sfx/failed.wav")

@onready var timer_label: Label = %SortingTimerLabel
@onready var progress_label: Label = %SortingProgressLabel
@onready var error_label: Label = %SortingErrorLabel
@onready var items_container: GridContainer = %WasteItems
@onready var result_label: Label = %SortingResultLabel
@onready var organic_bin: TextureButton = %OrganicBin
@onready var inorganic_bin: TextureButton = %InorganicBin
@onready var hazardous_bin: TextureButton = %HazardousBin

var remaining_time: float
var correct_count: int = 0
var error_count: int = 0
var selected_item: TextureButton = null
var selected_category: int = -1
var item_count: int = ITEM_TEXTURES.size()
var finished: bool = false
var last_countdown_second: int = -1

func _ready() -> void:
	remaining_time = activity_duration
	_configure_bins()
	_create_items()
	_update_hud()

func _process(delta: float) -> void:
	if finished:
		return
	remaining_time = max(remaining_time - delta, 0.0)
	timer_label.text = "Mini-game time: %02d" % ceili(remaining_time)
	_play_countdown_tick()
	if remaining_time <= 0.0:
		_finish(false)

func _configure_bins() -> void:
	var bins: Array[TextureButton] = [organic_bin, inorganic_bin, hazardous_bin]
	for index in range(bins.size()):
		bins[index].stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		bins[index].ignore_texture_size = true
		bins[index].tooltip_text = ["Organic", "Inorganic", "Hazardous"][index]

func _create_items() -> void:
	for child in items_container.get_children():
		child.free()
	for index in range(ITEM_TEXTURES.size()):
		var category: int = ITEM_CATEGORIES[index]
		var item := TextureButton.new()
		item.texture_normal = ITEM_TEXTURES[index]
		item.texture_hover = ITEM_TEXTURES[index]
		item.texture_pressed = ITEM_TEXTURES[index]
		item.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		item.ignore_texture_size = true
		item.custom_minimum_size = Vector2(68, 68)
		item.set_meta("category", category)
		item.set_meta("sound", ITEM_SOUNDS[index])
		item.tooltip_text = ["Organic", "Inorganic", "Hazardous"][category]
		item.pressed.connect(_select_item.bind(item, category))
		items_container.add_child(item)

func _select_item(item: TextureButton, category: int) -> void:
	if finished or item.disabled:
		return
	selected_item = item
	selected_category = category
	for child in items_container.get_children():
		child.modulate = Color.WHITE
	item.modulate = Color(1.0, 0.85, 0.35, 1.0)

func _on_bin_pressed(category: int) -> void:
	if finished or selected_item == null:
		return
	if category == selected_category:
		MiniGameAudio.play(self, selected_item.get_meta("sound") as AudioStream)
		selected_item.disabled = true
		selected_item.hide()
		correct_count += 1
		selected_item = null
		selected_category = -1
		if correct_count >= item_count:
			_finish(true)
	else:
		error_count += 1
		if error_count >= max_errors:
			_finish(false)
	_update_hud()

func _update_hud() -> void:
	progress_label.text = "Sorted: %d / %d" % [correct_count, item_count]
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
		result = resolver.call(
			"get_result",
			activity,
			true,
			remaining_time,
			error_count
		)
	result_label.text = "GREAT" if result == 1 else "AWESOME" if result == 2 else "FAILED"
	mini_game_finished.emit(result, remaining_time, correct_count, error_count)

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
