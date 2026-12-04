extends Control

signal bonus_finished(total_bonus: int)

const BALLOON_TEXTURE: Texture2D = preload("res://assets/art/UI/Win_Lose_UI/purple-balloon-helium-floating-icon.png")

@export var bonus_duration: float = 20.0
@export var balloon_points: int = 25
@export_range(0.1, 30.0, 0.1) var balloon_lifetime: float = 4.0

@onready var timer_label: Label = %BonusTimerLabel
@onready var points_label: Label = %BonusPointsLabel
@onready var balloon_layer: Control = %BalloonLayer

var remaining_time: float
var bonus_points: int = 0
var finished: bool = false
var spawn_remaining: float = 0.0

func _ready() -> void:
	remaining_time = bonus_duration
	_update_hud()

func _process(delta: float) -> void:
	if finished:
		return
	remaining_time = max(remaining_time - delta, 0.0)
	spawn_remaining -= delta
	if spawn_remaining <= 0.0:
		_spawn_balloon()
		spawn_remaining = 0.5
	_update_hud()
	if remaining_time <= 0.0:
		_finish()

func _spawn_balloon() -> void:
	if balloon_layer.get_child_count() >= 12:
		return
	var balloon := Button.new()
	balloon.text = ""
	var normal_style := StyleBoxTexture.new()
	normal_style.texture = BALLOON_TEXTURE
	var hover_style := StyleBoxTexture.new()
	hover_style.texture = BALLOON_TEXTURE
	hover_style.modulate_color = Color(1.08, 1.08, 1.08, 1.0)
	var pressed_style := StyleBoxTexture.new()
	pressed_style.texture = BALLOON_TEXTURE
	pressed_style.modulate_color = Color(0.88, 0.88, 0.88, 1.0)
	balloon.add_theme_stylebox_override("normal", normal_style)
	balloon.add_theme_stylebox_override("hover", hover_style)
	balloon.add_theme_stylebox_override("pressed", pressed_style)
	balloon.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	balloon.custom_minimum_size = Vector2(96, 96)
	balloon.size = Vector2(96, 96)
	balloon.position = Vector2(
		randf_range(24.0, max(24.0, balloon_layer.size.x - 120.0)),
		randf_range(24.0, max(24.0, balloon_layer.size.y - 120.0))
	)
	balloon.pressed.connect(_pop_balloon.bind(balloon))
	balloon_layer.add_child(balloon)
	var lifetime_timer := Timer.new()
	lifetime_timer.name = "LifetimeTimer"
	lifetime_timer.one_shot = true
	lifetime_timer.timeout.connect(balloon.queue_free)
	balloon.add_child(lifetime_timer)
	lifetime_timer.start(balloon_lifetime)

func _pop_balloon(balloon: Button) -> void:
	if finished:
		return
	bonus_points += balloon_points
	balloon.queue_free()
	_update_hud()

func _update_hud() -> void:
	timer_label.text = "Bonus time: %02d" % ceili(remaining_time)
	points_label.text = "Bonus: %d" % bonus_points

func _finish() -> void:
	if finished:
		return
	finished = true
	bonus_finished.emit(bonus_points)
