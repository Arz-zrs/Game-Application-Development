extends Control

signal level_selected

const LEVEL_PATHS: Array[String] = [
	"res://scenes/game/levels/level_1.tscn",
	"res://scenes/game/levels/level_2.tscn",
	"res://scenes/game/levels/level_3.tscn",
]
const TUTORIAL_PATH: String = "res://scenes/game/levels/level_0.tscn"
const ACTIVE_STAR_TEXTURE: Texture2D = preload("res://assets/art/UI/Win_Lose_UI/star.png")
const INACTIVE_STAR_TEXTURE: Texture2D = preload("res://assets/art/UI/Win_Lose_UI/star 2.png")

@onready var tutorial_button: Button = $Map/TutorialButton
@onready var level_buttons: Array[Button] = [
	$Map/Level1Button,
	$Map/Level2Button,
	$Map/Level3Button,
]
@onready var star_groups: Array[Node2D] = [
	$Map/TutorialStars,
	$Map/Level1Stars,
	$Map/Level2Stars,
	$Map/Level3Stars,
]

var level_paths: Array[String] = LEVEL_PATHS

func _ready() -> void:
	_prepare_star_groups()
	_apply_unlocks()
	_apply_stars()

func _prepare_star_groups() -> void:
	for group in star_groups:
		for child in group.get_children():
			if child is Sprite2D:
				child.visible = false

func _apply_unlocks() -> void:
	var game_state := GameState.get_or_create_state()
	for index in range(level_buttons.size()):
		var level_path: String = LEVEL_PATHS[index]
		var level_state: LevelState = game_state.level_states.get(level_path)
		var unlocked: bool = index == 0 or (level_state != null and level_state.unlocked)
		level_buttons[index].disabled = not unlocked
		if level_state == null:
			GameState.get_level_state(level_path)

func _apply_stars() -> void:
	_set_star_group(star_groups[0], 0, false)
	for index in range(LEVEL_PATHS.size()):
		_set_star_group(star_groups[index + 1], GameState.get_level_stars(LEVEL_PATHS[index]), true)

func _set_star_group(group: Node2D, star_count: int, show_inactive: bool = true) -> void:
	var stars: Array[Sprite2D] = []
	for child in group.get_children():
		if child is Sprite2D:
			stars.append(child)
	for index in range(stars.size()):
		var earned: bool = index < star_count
		stars[index].texture = ACTIVE_STAR_TEXTURE if earned else INACTIVE_STAR_TEXTURE
		stars[index].visible = earned or show_inactive

func _on_tutorial_pressed() -> void:
	var level_state: LevelState = GameState.get_level_state(TUTORIAL_PATH)
	if level_state:
		level_state.tutorial_read = false
		GlobalState.save()
	GameState.set_checkpoint_level_path(TUTORIAL_PATH)
	level_paths = [TUTORIAL_PATH]
	level_selected.emit()

func _on_level_pressed(index: int) -> void:
	if index < 0 or index >= LEVEL_PATHS.size():
		return
	if level_buttons[index].disabled:
		return
	GameState.set_checkpoint_level_path(LEVEL_PATHS[index])
	level_paths = [LEVEL_PATHS[index]]
	level_selected.emit()

func _on_back_pressed() -> void:
	hide()
