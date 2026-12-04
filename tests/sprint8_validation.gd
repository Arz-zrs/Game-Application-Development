extends SceneTree

var failures: int = 0
var captured_result: int = -1
var captured_remaining: float = -1.0
var captured_actions: int = -1
var captured_errors: int = -1
var warning_count: int = 0
var completion_count: int = 0
var captured_level_path: String = ""
var captured_level_lost: bool = false

class StageOutcomeProbe:
	extends "res://scripts/stage/stage_controller.gd"

	func _ready() -> void:
		pass

func _initialize() -> void:
	if "--minigame-only" in OS.get_cmdline_user_args():
		call_deferred("_run_minigame_validation")
	else:
		call_deferred("_run_validation")

func _run_minigame_validation() -> void:
	_validate_scoring_and_stars()
	await _validate_zero_star_stage_loss()
	await _validate_trash_collector()
	await _validate_waste_sorting()
	await _validate_drain_cleaner()
	await _validate_river_cleaner()
	await _validate_pipe_puzzle()
	for child in root.get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.free()
	if failures == 0:
		print("Minigame validation passed")
		quit(0)
	else:
		push_error("Minigame validation failed: %d check(s)" % failures)
		quit(1)

func _run_validation() -> void:
	_validate_countdown_signals()
	_validate_scoring_and_stars()
	await _validate_stage_timers()
	await _validate_tutorial_selection()
	await _validate_zero_star_stage_loss()
	_validate_reset_checkpoint()
	await _validate_trash_collector()
	await _validate_waste_sorting()
	await _validate_drain_cleaner()
	await _validate_river_cleaner()
	await _validate_pipe_puzzle()
	await _validate_bonus_balloon_lifetime()
	await _validate_scene_loads()
	if failures == 0:
		print("Sprint 8 validation passed")
		quit(0)
	else:
		push_error("Sprint 8 validation failed: %d check(s)" % failures)
		quit(1)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _capture_mini_game_result(result: int, remaining: float, actions: int, errors: int) -> void:
	captured_result = result
	captured_remaining = remaining
	captured_actions = actions
	captured_errors = errors

func _capture_warning() -> void:
	warning_count += 1

func _capture_completion() -> void:
	completion_count += 1

func _capture_level_changed(level_path: String) -> void:
	captured_level_path = level_path

func _capture_level_lost() -> void:
	captured_level_lost = true

func _reset_capture() -> void:
	captured_result = -1
	captured_remaining = -1.0
	captured_actions = -1
	captured_errors = -1

func _validate_stage_timers() -> void:
	GameState.get_or_create_state()
	var tutorial_state: LevelState = GameState.get_level_state("res://scenes/game/levels/level_0.tscn")
	var tutorial_was_read: bool = tutorial_state.tutorial_read
	tutorial_state.tutorial_read = false
	GlobalState.save()
	var stage = await _instantiate_scene("res://scenes/game/levels/level_0.tscn")
	if stage == null:
		tutorial_state.tutorial_read = tutorial_was_read
		GlobalState.save()
		return
	_validate_stage_ground(stage)
	_validate_activity_time_limits(stage, "Level 0")
	_check(stage.tutorial_overlay.visible, "Level 0 tutorial should open automatically.")
	_check(stage.tutorial_overlay.z_index > 10, "Tutorial overlay should stay above stage HUD controls.")
	_check(stage.tutorial_overlay.mouse_filter == Control.MOUSE_FILTER_STOP, "Tutorial overlay should capture pointer input.")
	_check(stage.tutorial_next_button.custom_minimum_size.x >= 150.0, "Tutorial dialog buttons should provide readable horizontal padding.")
	_check(
		stage.tutorial_next_button.pressed.is_connected(stage._on_tutorial_next_pressed),
		"Tutorial Next button should be connected to its handler."
	)
	_check(stage.stage_runtime.activities.size() == 3, "Level 0 should reuse Stage 1's activities.")
	var tutorial_stage_time: float = stage.stage_runtime.stage_remaining
	stage.call("_process", 3.0)
	_check(is_equal_approx(stage.stage_runtime.stage_remaining, tutorial_stage_time), "Stage timer should pause while the tutorial is open.")
	stage.tutorial_next_button.pressed.emit()
	_check(stage.tutorial_step == 1, "Tutorial Next should advance to the next instruction.")
	stage.tutorial_skip_button.pressed.emit()
	_check(not stage.tutorial_overlay.visible, "Tutorial Skip button should close the tutorial.")
	stage.call("_open_tutorial")
	stage.tutorial_previous_button.pressed.emit()
	_check(stage.tutorial_step == 0, "Tutorial Previous should remain on the first step.")
	stage.tutorial_next_button.pressed.emit()
	_check(stage.tutorial_step == 1, "Tutorial Next button should still advance after reopening the tutorial.")
	stage.tutorial_previous_button.pressed.emit()
	_check(stage.tutorial_step == 0, "Tutorial Previous should return to the prior instruction.")
	var tutorial_stars: int = tutorial_state.stars
	var tutorial_unlocked: bool = tutorial_state.unlocked
	stage.call("_save_stage_result", 3)
	_check(tutorial_state.stars == tutorial_stars, "Level 0 should not save stage stars.")
	_check(tutorial_state.unlocked == tutorial_unlocked, "Level 0 should not change stage unlocks.")
	stage.tutorial_step = stage.TUTORIAL_STEPS.size() - 1
	stage.call("_update_tutorial")
	stage.call("_on_tutorial_next_pressed")
	_check(not stage.tutorial_overlay.visible, "Begin Stage should close the tutorial.")
	_check(stage.level_state.tutorial_read, "Beginning the stage should mark the tutorial as read.")
	_check(is_equal_approx(stage.bubble_spawn_remaining, 0.0), "Beginning the stage should schedule the first bubble.")
	stage.call("_open_tutorial")
	stage.call("_on_tutorial_skip_pressed")
	_check(not stage.tutorial_overlay.visible, "Skip should close the tutorial.")
	_check(stage.level_state.tutorial_read, "Skipping should mark the tutorial as read.")
	captured_level_path = ""
	stage.level_changed.connect(_capture_level_changed)
	var skip_tutorial_button: Button = stage.get_node("SkipTutorialButton")
	_check(skip_tutorial_button.text == "Skip Tutorial", "Level 0 button should identify its skip action.")
	_check(skip_tutorial_button.z_index > stage.tutorial_overlay.z_index, "Skip Tutorial should remain visible above the tutorial overlay.")
	skip_tutorial_button.pressed.emit()
	_check(stage.skip_tutorial_confirmation.visible, "Skip Tutorial should ask for confirmation.")
	_check(captured_level_path.is_empty(), "Skip Tutorial should wait for confirmation before transitioning.")
	stage.skip_tutorial_confirmation.confirmed.emit()
	_check(captured_level_path == "res://scenes/game/levels/level_1.tscn", "Skip Tutorial should transition to Level 1.")
	_check(stage.level_state.tutorial_read, "Skipping Level 0 should mark its tutorial as read.")
	stage.level_state.tutorial_read = tutorial_was_read
	GlobalState.save()
	stage.bubble_spawn_remaining = 100.0
	var activity = stage.stage_runtime.activities[0]
	activity.make_available()
	activity.bubble_remaining = 20.0
	_check(activity.open(), "Available activity should open.")
	var mock_mini_game := Node.new()
	stage.add_child(mock_mini_game)
	stage.active_mini_game = mock_mini_game
	stage.mini_game_active = true
	var stage_before: float = stage.stage_runtime.stage_remaining
	stage.call("_process", 2.0)
	_check(is_equal_approx(stage.stage_runtime.stage_remaining, stage_before - 2.0), "Stage time should continue during a mini-game.")
	_check(is_equal_approx(activity.bubble_remaining, 20.0), "Active mini-game should pause its bubble timer.")
	mock_mini_game.free()
	stage.active_mini_game = null
	stage.mini_game_active = false
	_check(activity.leave_unfinished(), "Unfinished activity should return to available.")
	stage.call("_process", 1.0)
	_check(is_equal_approx(activity.bubble_remaining, 19.0), "Returning unfinished should resume bubble time from its remainder.")
	await _remove_scene(stage)

	var stage_two = await _instantiate_scene("res://scenes/game/levels/level_2.tscn")
	if stage_two:
		_validate_stage_ground(stage_two)
		_validate_activity_time_limits(stage_two, "Stage 2")
		_check(stage_two.stage_runtime.activities.size() == 4, "Stage 2 should configure four activity types.")
		_check(stage_two.stage_runtime.config.stage_duration == 210.0, "Stage 2 should use its configured duration.")
		_check(stage_two.stage_time_progress.max_value == 210.0, "Stage 2 timer meter should use the configured stage duration.")
		_check(stage_two.stage_time_progress.anchor_left == 1.0, "Stage timer meter should be anchored to the right edge.")
		_check(stage_two.get_node_or_null("TopHud/StarLabel") == null, "Scoreboard should show stars without a text label.")
		stage_two.stage_runtime.stage_remaining = 105.0
		stage_two.call("_update_hud")
		_check(is_equal_approx(stage_two.stage_time_progress.value, 105.0), "Stage 2 timer meter should track remaining stage time.")
		_check(stage_two.stage_score_label.text == "0", "Scoreboard should show the point total without a label.")
		_check(stage_two.star_icon_1.texture.resource_path.get_file() == "star 2.png", "Zero stars should use the inactive star art.")
		stage_two.stage_runtime.mini_game_points = 300
		stage_two.call("_update_hud")
		_check(stage_two.stage_score_label.text == "300", "Scoreboard should show the updated point total as a number.")
		_check(stage_two.star_icon_1.texture.resource_path.get_file() == "star.png", "Earned stars should use the active star art.")
		_check(stage_two.star_icon_2.texture.resource_path.get_file() == "star.png", "The second earned star should use the active star art.")
		_check(stage_two.star_icon_3.texture.resource_path.get_file() == "star 2.png", "Un-earned stars should use the inactive star art.")
		stage_two.call("_open_activity_popup", stage_two.stage_runtime.activities[1])
		_check(stage_two.popup_illustration.texture.resource_path.get_file() == "garbage.png", "Waste Sorting popup should use the sorting illustration.")
		stage_two.call("_open_activity_popup", stage_two.stage_runtime.activities[0])
		_check(stage_two.popup_illustration.texture.resource_path.get_file() == "notif level.png", "Other activity popups should use the notification illustration.")
		await _remove_scene(stage_two)

	var stage_three = await _instantiate_scene("res://scenes/game/levels/level_3.tscn")
	if stage_three:
		_validate_stage_ground(stage_three)
		_validate_activity_time_limits(stage_three, "Stage 3")
		_check(stage_three.stage_runtime.activities.size() == 5, "Stage 3 should include all five activity types.")
		_check(stage_three.stage_runtime.config.stage_duration == 240.0, "Stage 3 should use its configured duration.")
		await _remove_scene(stage_three)

	var main_stage = await _instantiate_scene("res://scenes/game/levels/level_1.tscn")
	if main_stage:
		_validate_stage_ground(main_stage)
		_check(main_stage.get_node_or_null("TutorialOverlay") == null, "Level 1 should not contain the tutorial overlay.")
		_check(main_stage.stage_runtime.activities.size() == 3, "Level 1 should use the Stage 1 activity configuration.")
		var main_stage_time: float = main_stage.stage_runtime.stage_remaining
		main_stage.call("_process", 1.0)
		_check(is_equal_approx(main_stage.stage_runtime.stage_remaining, main_stage_time - 1.0), "Level 1 should run without opening the tutorial.")
		await _remove_scene(main_stage)

func _validate_activity_time_limits(stage: Node, stage_name: String) -> void:
	for activity in stage.stage_runtime.activities:
		_check(
			is_equal_approx(activity.config.mini_game_duration, 30.0),
			"%s mini-game timers should be 30 seconds." % stage_name
		)

func _validate_countdown_signals() -> void:
	var timer_script: GDScript = load("res://scripts/timers/countdown_timer.gd")
	var timer = timer_script.new(2.0, 1.0)
	timer.warning.connect(_capture_warning)
	timer.completed.connect(_capture_completion)
	timer.start()
	timer.tick(1.0)
	_check(warning_count == 1, "Countdown warning should emit once at the configured threshold.")
	timer.pause()
	timer.tick(0.5)
	_check(is_equal_approx(timer.remaining, 1.0), "Paused countdown should retain its remaining time.")
	timer.resume()
	timer.tick(1.0)
	timer.tick(1.0)
	_check(completion_count == 1, "Countdown completion should emit exactly once.")
	_check(timer.remaining == 0.0, "Countdown should clamp at zero.")

func _validate_stage_ground(stage: Node) -> void:
	var ground := stage.get_node_or_null("StageGround") as TileMapLayer
	_check(ground != null, "Main stages should include the shared ground TileMapLayer.")
	if ground == null:
		return
	_check(ground.tile_set.tile_size == Vector2i(128, 64), "Stage ground should use 128 × 64 px isometric tiles.")
	_check(
		ground.tile_set.tile_layout == TileSet.TILE_LAYOUT_DIAMOND_DOWN,
		"Stage ground should use the diamond-down isometric layout."
	)
	var cafe_source := ground.tile_set.get_source(13) as TileSetAtlasSource
	var hospital_source := ground.tile_set.get_source(14) as TileSetAtlasSource
	var building_6_source := ground.tile_set.get_source(19) as TileSetAtlasSource
	var tree_1_source := ground.tile_set.get_source(20) as TileSetAtlasSource
	var building_3_source := ground.tile_set.get_source(21) as TileSetAtlasSource
	var building_4_source := ground.tile_set.get_source(22) as TileSetAtlasSource
	var building_5_source := ground.tile_set.get_source(23) as TileSetAtlasSource
	var floor_base_source := ground.tile_set.get_source(15) as TileSetAtlasSource
	var road_source := ground.tile_set.get_source(16) as TileSetAtlasSource
	var road_4_way_source := ground.tile_set.get_source(17) as TileSetAtlasSource
	_check(
		floor_base_source != null and floor_base_source.get_tile_texture_region(Vector2i.ZERO).size == Vector2i(128, 64),
		"Floor base atlas region should match one isometric ground tile."
	)
	_check(
		road_source != null and road_source.get_tile_texture_region(Vector2i.ZERO).size == Vector2i(128, 64),
		"Road atlas region should match one isometric ground tile."
	)
	_check(
		floor_base_source != null and floor_base_source.texture.get_size() == Vector2(128, 64),
		"Floor base should import at one isometric ground tile resolution."
	)
	_check(
		road_source != null and road_source.texture.get_size() == Vector2(128, 64),
		"Road should import at one isometric ground tile resolution."
	)
	_check(
		road_4_way_source != null and road_4_way_source.get_tile_texture_region(Vector2i.ZERO).size == Vector2i(256, 128),
		"Four-way junction should fill a 2 × 2 tile intersection."
	)
	_check(
		road_4_way_source != null and road_4_way_source.texture.get_size() == Vector2(256, 128),
		"Four-way junction should import at a 2 × 2 tile footprint."
	)
	_check(
		cafe_source != null and cafe_source.get_tile_texture_region(Vector2i.ZERO).size == Vector2i(128, 80),
		"Cafe tile atlas region should preserve the full imported sprite."
	)
	_check(
		hospital_source != null and hospital_source.get_tile_texture_region(Vector2i.ZERO).size == Vector2i(128, 80),
		"Hospital tile atlas region should preserve the full imported sprite."
	)
	_check(
		cafe_source != null and cafe_source.texture.get_size() == Vector2(128, 80),
		"Cafe sprite should import at one ground tile wide while preserving its aspect ratio."
	)
	_check(
		cafe_source != null and cafe_source.get_tile_data(Vector2i.ZERO, 0).texture_origin == Vector2i(0, -17),
		"Cafe tile origin should align its baked sidewalk base to the map cell."
	)
	_check(
		hospital_source != null and hospital_source.texture.get_size() == Vector2(128, 80),
		"Hospital sprite should import at one ground tile wide while preserving its aspect ratio."
	)
	_check(
		hospital_source != null and hospital_source.get_tile_data(Vector2i.ZERO, 0).texture_origin == Vector2i(0, -18),
		"Hospital tile origin should align its baked sidewalk base to the map cell."
	)
	_check(
		building_3_source != null and building_3_source.get_tile_texture_region(Vector2i.ZERO).size == Vector2i(128, 80),
		"Building 3 atlas region should preserve its full one-tile-wide sprite."
	)
	_check(
		building_3_source != null and building_3_source.texture.get_size() == Vector2(128, 80),
		"Building 3 should import at one tile wide while preserving its aspect ratio."
	)
	_check(
		building_3_source != null and building_3_source.get_tile_data(Vector2i.ZERO, 0).texture_origin == Vector2i(0, -16),
		"Building 3 tile origin should align its ground base to the map cell."
	)
	_check(
		building_4_source != null and building_4_source.get_tile_texture_region(Vector2i.ZERO).size == Vector2i(128, 74),
		"Building 4 atlas region should preserve its full one-tile-wide sprite."
	)
	_check(
		building_4_source != null and building_4_source.texture.get_size() == Vector2(128, 74),
		"Building 4 should import at one tile wide while preserving its aspect ratio."
	)
	_check(
		building_4_source != null and building_4_source.get_tile_data(Vector2i.ZERO, 0).texture_origin == Vector2i(0, -21),
		"Building 4 tile origin should align its ground base to the map cell."
	)
	_check(
		building_5_source != null and building_5_source.get_tile_texture_region(Vector2i.ZERO).size == Vector2i(128, 97),
		"Building 5 atlas region should preserve its full one-tile-wide sprite."
	)
	_check(
		building_5_source != null and building_5_source.texture.get_size() == Vector2(128, 97),
		"Building 5 should import at one tile wide while preserving its aspect ratio."
	)
	_check(
		building_5_source != null and building_5_source.get_tile_data(Vector2i.ZERO, 0).texture_origin == Vector2i(0, -34),
		"Building 5 tile origin should align its ground base to the map cell."
	)
	_check(
		building_6_source != null and building_6_source.get_tile_texture_region(Vector2i.ZERO).size == Vector2i(128, 80),
		"Building 6 atlas region should preserve its full imported sprite."
	)
	_check(
		building_6_source != null and building_6_source.get_tile_data(Vector2i.ZERO, 0).texture_origin == Vector2i(0, -8),
		"Building 6 tile origin should align its ground base to the map cell."
	)
	_check(
		building_6_source != null and building_6_source.get_tile_data(Vector2i.ZERO, 0).z_index == 1,
		"Building 6 should render above ground tiles."
	)
	_check(
		tree_1_source != null and tree_1_source.get_tile_texture_region(Vector2i.ZERO).size == Vector2i(128, 97),
		"Tree 1 atlas region should preserve its full imported sprite."
	)
	_check(
		tree_1_source != null and tree_1_source.texture.get_size() == Vector2(128, 97),
		"Tree 1 should import at its full 128 × 97 px size."
	)
	_check(
		tree_1_source != null and tree_1_source.get_tile_data(Vector2i.ZERO, 0).texture_origin == Vector2i(0, -19),
		"Tree 1 tile origin should align its ground base to the map cell."
	)
	_check(
		tree_1_source != null and tree_1_source.get_tile_data(Vector2i.ZERO, 0).z_index == 1,
		"Tree 1 should render above ground tiles."
	)
	_check(
		cafe_source != null and cafe_source.get_tile_data(Vector2i.ZERO, 0).z_index == 1,
		"Cafe tile should render above ground cells."
	)
	_check(
		hospital_source != null and hospital_source.get_tile_data(Vector2i.ZERO, 0).z_index == 1,
		"Hospital tile should render above ground cells."
	)
	var expects_stage_one_layout: bool = (
		stage.scene_file_path.ends_with("level_0.tscn")
		or stage.scene_file_path.ends_with("level_1.tscn")
	)
	if expects_stage_one_layout:
		_check(not ground.get_used_cells().is_empty(), "Stage 1 should retain its manually painted map.")
		_check(_count_ground_source_cells(ground, 13) > 0, "Stage 1 should include painted cafe tiles.")
		for ui_path in ["TopHud", "BubbleLayer", "ActivityPopup", "MiniGamePanel", "StageResult"]:
			var ui_layer := stage.get_node_or_null(ui_path) as CanvasItem
			_check(ui_layer != null and ui_layer.z_index > 1, "%s should render above building tiles." % ui_path)
		var tutorial_overlay := stage.get_node_or_null("TutorialOverlay") as CanvasItem
		if tutorial_overlay != null:
			_check(tutorial_overlay.z_index > 1, "The tutorial overlay should render above building tiles.")
		_validate_minigame_draw_order(stage)

func _count_ground_source_cells(ground: TileMapLayer, source_id: int) -> int:
	var count: int = 0
	for cell in ground.get_used_cells():
		if ground.get_cell_source_id(cell) == source_id:
			count += 1
	return count

func _validate_minigame_draw_order(stage: Node) -> void:
	var mini_game_scene := load("res://scenes/game/mini_games/trash_collector/trash_collector.tscn") as PackedScene
	var mini_game := mini_game_scene.instantiate() as Control
	stage.set("active_mini_game", mini_game)
	stage.call("_add_active_mini_game")
	_check(mini_game.z_index > 2, "Mini-games should render above the Stage HUD and building tiles.")
	mini_game.queue_free()
	stage.set("active_mini_game", null)

func _validate_tutorial_selection() -> void:
	var scene = await _instantiate_scene("res://scenes/menus/level_select_menu/level_select_menu.tscn")
	if scene == null:
		return
	var tutorial_path: String = "res://scenes/game/levels/level_0.tscn"
	var level_state: LevelState = GameState.get_level_state(tutorial_path)
	var tutorial_was_read: bool = level_state.tutorial_read
	var previous_checkpoint: String = GameState.get_checkpoint_level_path()
	var previous_selection_count: int = completion_count
	scene.level_selected.connect(_capture_completion)
	scene.call("_on_tutorial_pressed")
	_check(completion_count == previous_selection_count + 1, "Tutorial selection should emit the level-selected signal.")
	_check(GameState.get_checkpoint_level_path() == tutorial_path, "Tutorial selection should route to Level 0.")
	_check(scene.level_paths == [tutorial_path], "Tutorial selection should load only Level 0.")
	_check(not level_state.tutorial_read, "Tutorial selection should reset the Level 0 tutorial.")
	GameState.set_checkpoint_level_path(previous_checkpoint)
	level_state.tutorial_read = tutorial_was_read
	GlobalState.save()
	await _remove_scene(scene)

func _validate_zero_star_stage_loss() -> void:
	captured_level_lost = false
	var stage := StageOutcomeProbe.new()
	var stage_config = load("res://scripts/stage/stage_config.gd").new()
	var activity_config = load("res://scripts/stage/activity_config.gd").new()
	activity_config.id = "zero_star_probe"
	activity_config.awesome_points = 150
	stage_config.activities.append(activity_config)
	stage.stage_runtime = load("res://scripts/stage/stage_runtime.gd").new(stage_config)
	for child_data in [
		["StageTimerLabel", Label.new()],
		["StageScoreLabel", Label.new()],
		["StarLabel", Label.new()],
		["BubbleLayer", Control.new()],
		["ActivityPopup", PanelContainer.new()],
		["PopupTitle", Label.new()],
		["PopupObjective", Label.new()],
		["PopupBubbleTimer", Label.new()],
		["MiniGamePanel", PanelContainer.new()],
		["MiniGameTitle", Label.new()],
		["MiniGameObjective", Label.new()],
		["MiniGameTimerLabel", Label.new()],
		["StageResult", PanelContainer.new()],
		["ResultText", Label.new()],
	]:
		var child: Node = child_data[1]
		child.name = child_data[0]
		child.unique_name_in_owner = true
		if child.name == "StageResult":
			(child as Control).hide()
		stage.add_child(child)
		child.owner = stage
	stage.level_lost.connect(_capture_level_lost)
	stage.stage_runtime.mini_game_points = 1
	_check(stage.stage_runtime.get_star_count() == 0, "A score below the one-star threshold should have no stars.")
	root.add_child(stage)
	await process_frame
	stage.call("_end_stage")
	_check(captured_level_lost, "A stage with zero stars should emit the level-lost signal.")
	_check(not stage.get_node("%StageResult").visible, "A zero-star stage should not show the win result.")
	await _remove_scene(stage)

func _validate_reset_checkpoint() -> void:
	var game_state: GameState = GameState.get_or_create_state()
	var previous_level_states: Dictionary = game_state.level_states.duplicate()
	var previous_current_path: String = game_state.current_level_path
	var previous_checkpoint_path: String = game_state.checkpoint_level_path
	var previous_play_time: int = game_state.play_time
	var previous_total_time: int = game_state.total_time
	var previous_tutorial_unlocked: bool = game_state.tutorial_unlocked

	GameState.reset()
	_check(
		GameState.get_checkpoint_level_path() == GameState.INITIAL_LEVEL_PATH,
		"Resetting game data should set the tutorial as the starting checkpoint."
	)
	_check(GameState.get_current_level_path().is_empty(), "Resetting game data should clear the current level.")
	var fresh_tutorial_state: LevelState = GameState.get_level_state(GameState.INITIAL_LEVEL_PATH)
	_check(fresh_tutorial_state != null and not fresh_tutorial_state.tutorial_read, "A fresh tutorial should be unread.")

	game_state.level_states = previous_level_states
	game_state.current_level_path = previous_current_path
	game_state.checkpoint_level_path = previous_checkpoint_path
	game_state.play_time = previous_play_time
	game_state.total_time = previous_total_time
	game_state.tutorial_unlocked = previous_tutorial_unlocked
	GlobalState.save()

func _validate_scoring_and_stars() -> void:
	var activity_script: GDScript = load("res://scripts/stage/activity_config.gd")
	var stage_config_script: GDScript = load("res://scripts/stage/stage_config.gd")
	var runtime_script: GDScript = load("res://scripts/stage/stage_runtime.gd")
	var resolver_script: GDScript = load("res://scripts/scoring/score_resolver.gd")
	var stage_config = stage_config_script.new()
	for index in range(4):
		var activity = activity_script.new()
		activity.id = "score_%d" % index
		activity.great_points = 100
		activity.awesome_points = 150
		stage_config.activities.append(activity)
	var runtime = runtime_script.new(stage_config)

	_check(resolver_script.call("get_result", stage_config.activities[0], false, 20.0, 0) == 0, "Unmet objective must fail.")
	_check(resolver_script.call("get_points", 0, stage_config.activities[0]) == 0, "FAILED must award zero points.")
	_check(resolver_script.call("get_points", 1, stage_config.activities[0]) == 100, "GREAT must award configured points.")
	_check(resolver_script.call("get_points", 2, stage_config.activities[0]) == 150, "AWESOME must award configured points.")
	_check(runtime.resolve_activity(runtime.activities[0], 0) == 0, "FAILED must award zero points.")
	_check(runtime.failed_count == 1, "FAILED must be counted once.")
	_check(runtime.resolve_activity(runtime.activities[0], 2) == 0, "A resolved activity must not award points twice.")

	_check(runtime.resolve_activity(runtime.activities[1], 2) == 150, "AWESOME must award configured points.")
	_check(runtime.get_star_count() == 1, "25% score should award one star.")
	_check(runtime.resolve_activity(runtime.activities[2], 2) == 150, "Second AWESOME should award configured points.")
	_check(runtime.get_star_count() == 2, "50% score should award two stars.")
	_check(runtime.resolve_activity(runtime.activities[3], 2) == 150, "Third AWESOME should award configured points.")
	_check(runtime.get_star_count() == 3, "75% score should award three stars.")
	runtime.bonus_points = 50
	_check(runtime.get_final_score() == 500, "Final score should include bonus points.")

func _instantiate_scene(path: String):
	var packed_scene: PackedScene = load(path)
	_check(packed_scene != null, "Could not load scene: %s" % path)
	if packed_scene == null:
		return null
	var instance: Node = packed_scene.instantiate()
	root.add_child(instance)
	await process_frame
	return instance

func _remove_scene(instance: Node) -> void:
	if is_instance_valid(instance):
		instance.queue_free()
		await process_frame

func _validate_trash_collector() -> void:
	_reset_capture()
	var scene = await _instantiate_scene("res://scenes/game/mini_games/trash_collector/trash_collector.tscn")
	if scene == null:
		return
	var initial_items: Array = scene.get_node("%ItemsLayer").get_children()
	_check(
		scene.target_count >= 8 and scene.target_count <= 14,
		"Trash Collector should randomly choose a count in its configured default range."
	)
	_check(initial_items.size() == scene.target_count, "Trash Collector should spawn its selected random count.")
	scene.minimum_trash_count = 2
	scene.maximum_trash_count = 2
	scene.call("_spawn_trash_items")
	var items: Array = scene.get_node("%ItemsLayer").get_children()
	_check(items.size() == 2, "Trash Collector should honor its configured spawn range.")
	_check(
		items[0] is TextureButton and items[0].texture_normal != null,
		"Trash Collector items should use supplied art."
	)
	if items.size() >= 2:
		_check(items[0].global_position != items[1].global_position, "Trash Collector items should get distinct ground positions.")
		var ground_top: float = scene.get_viewport_rect().size.y * 0.35
		var ground_bottom: float = scene.get_viewport_rect().size.y * 0.78
		for item in items:
			_check(
				item.global_position.y >= ground_top and item.global_position.y <= ground_bottom,
				"Trash Collector items should spawn on the ground."
			)
	scene.mini_game_finished.connect(_capture_mini_game_result)
	scene.call("_collect_item", items[0])
	scene.call("_collect_item", items[1])
	_check(captured_result == 2, "Collecting all trash quickly should resolve as AWESOME.")
	_check(captured_actions == 2, "Trash Collector should report its collected count.")
	await _remove_scene(scene)

func _validate_waste_sorting() -> void:
	_reset_capture()
	var success_scene = await _instantiate_scene("res://scenes/game/mini_games/waste_sorting/waste_sorting.tscn")
	if success_scene == null:
		return
	success_scene.mini_game_finished.connect(_capture_mini_game_result)
	var items: Array = success_scene.get_node("%WasteItems").get_children()
	_check(items.size() == 8, "Waste Sorting should display all eight waste items.")
	_check(success_scene.get_node("%Bins").get_child_count() == 3, "Waste Sorting should use three supplied category bins.")
	for index in range(items.size()):
		var category: int = items[index].get_meta("category")
		success_scene.call("_select_item", items[index], category)
		success_scene.call("_on_bin_pressed", category)
	_check(captured_result == 2, "Sorting every item correctly should resolve as AWESOME.")
	_check(captured_actions == 8, "Waste Sorting should report all correct sorts.")
	await _remove_scene(success_scene)

	_reset_capture()
	var failure_scene = await _instantiate_scene("res://scenes/game/mini_games/waste_sorting/waste_sorting.tscn")
	if failure_scene == null:
		return
	failure_scene.max_errors = 2
	failure_scene.mini_game_finished.connect(_capture_mini_game_result)
	var failure_items: Array = failure_scene.get_node("%WasteItems").get_children()
	failure_scene.call("_select_item", failure_items[0], 0)
	failure_scene.call("_on_bin_pressed", 1)
	failure_scene.call("_on_bin_pressed", 1)
	_check(captured_result == 0, "Waste Sorting should fail at the configured error limit.")
	_check(captured_errors == 2, "Waste Sorting should report the error count.")
	await _remove_scene(failure_scene)

func _validate_drain_cleaner() -> void:
	_reset_capture()
	var scene = await _instantiate_scene("res://scenes/game/mini_games/drain_cleaner/drain_cleaner.tscn")
	if scene == null:
		return
	var initial_clogs: Array = scene.get_node("%DrainItems").get_children()
	_check(
		scene.target_count >= 8 and scene.target_count <= 24,
		"Drain Cleaner should randomly choose a count in its configured default range."
	)
	_check(initial_clogs.size() == scene.target_count, "Drain Cleaner should spawn its selected random count.")
	var channel_rect: Rect2 = scene.call("_get_drain_channel_rect")
	var row_counts: Dictionary = {}
	for initial_clog in initial_clogs:
		var row_y: float = initial_clog.position.y
		row_counts[row_y] = int(row_counts.get(row_y, 0)) + 1
		_check(
			initial_clog.position.x >= channel_rect.position.x
			and initial_clog.position.x + initial_clog.size.x <= channel_rect.end.x,
			"Drain Cleaner clogs should fit inside the drain width."
		)
	for count in row_counts.values():
		_check(count <= 8, "Drain Cleaner should use eight columns or fewer per row.")
	_check(row_counts.values().has(8), "Drain Cleaner should fill eight columns before starting another row.")
	scene.minimum_clog_count = 1
	scene.maximum_clog_count = 1
	scene.call("_spawn_clogs")
	scene.mini_game_finished.connect(_capture_mini_game_result)
	var clog: TextureButton
	for child in scene.get_node("%DrainItems").get_children():
		if child is TextureButton:
			clog = child
			break
	_check(clog != null, "Drain Cleaner should create at least one selectable clog.")
	if clog == null:
		await _remove_scene(scene)
		return
	_check(clog.texture_normal != null, "Drain Cleaner clogs should use supplied waste art.")
	for child in scene.get_node("%DrainItems").get_children():
		_check(is_equal_approx(child.position.y, clog.position.y), "Drain Cleaner clogs should be arranged in one row.")
	scene.call("_clear_clog", clog)
	_check(captured_result == 2, "Clearing all drain clogs quickly should resolve as AWESOME.")
	_check(captured_actions == 1, "Drain Cleaner should report its cleared count.")
	await _remove_scene(scene)

func _validate_river_cleaner() -> void:
	_reset_capture()
	var scene = await _instantiate_scene("res://scenes/game/mini_games/river_cleaner/river_cleaner.tscn")
	if scene == null:
		return
	scene.target_count = 1
	scene.mini_game_finished.connect(_capture_mini_game_result)
	var water_player: AudioStreamPlayer = scene.running_water_player
	_check(is_instance_valid(water_player) and water_player.playing, "River Cleaner should start its water ambience.")
	var river_layer: Control = scene.get_node("%RiverLayer")
	var collector: Control = scene.get_node("%Collector")
	var return_button: Button = scene.get_node("Margin/VBox/ReturnButton")
	var river_lanes: Array[Rect2] = scene.call("_get_river_lane_rects")
	_check(river_lanes.size() == 3, "River Cleaner should define all three example river columns.")
	_check(
		is_equal_approx(
			collector.global_position.y + collector.size.y,
			return_button.global_position.y - 8.0
		),
		"River Cleaner collector should sit just above the stage return button."
	)
	_check(
		is_equal_approx(scene.call("_get_collector_x_bounds").x, 0.0)
		and is_equal_approx(
			scene.call("_get_collector_x_bounds").y,
			river_layer.size.x - collector.size.x
		),
		"River Cleaner collector should move freely across the playable width."
	)
	scene.call("_spawn_waste")
	var spawned_waste: TextureRect
	for child in scene.get_node("%RiverLayer").get_children():
		if child is TextureRect and child != scene.get_node("%Collector"):
			spawned_waste = child
			break
	_check(spawned_waste != null and spawned_waste.texture != null, "River Cleaner waste should use supplied art.")
	if is_instance_valid(spawned_waste):
		var spawned_on_river: bool = false
		for river_lane in river_lanes:
			if (
				spawned_waste.position.x >= river_lane.position.x
				and spawned_waste.position.x + spawned_waste.size.x <= river_lane.end.x
			):
				spawned_on_river = true
				break
		_check(
			spawned_on_river,
			"River Cleaner trash should spawn only in the three river columns: %s (%s) in %s"
			% [spawned_waste.position, spawned_waste.size, river_lanes]
		)
		spawned_waste.free()
	var waste := ColorRect.new()
	waste.name = "Waste"
	waste.size = Vector2(28, 28)
	waste.position = scene.get_node("%Collector").position
	waste.set_meta("target", true)
	scene.get_node("%RiverLayer").add_child(waste)
	scene.call("_move_waste", 0.01)
	_check(captured_result == 2, "Catching the river target should resolve as AWESOME.")
	_check(captured_actions == 1, "River Cleaner should report caught target count.")
	_check(not water_player.playing, "River Cleaner should stop its water ambience when it finishes.")
	await _remove_scene(scene)

	_reset_capture()
	var error_scene = await _instantiate_scene("res://scenes/game/mini_games/river_cleaner/river_cleaner.tscn")
	if error_scene == null:
		return
	error_scene.max_errors = 1
	error_scene.mini_game_finished.connect(_capture_mini_game_result)
	var decoy := ColorRect.new()
	decoy.name = "Waste"
	decoy.size = Vector2(28, 28)
	decoy.position = error_scene.get_node("%Collector").position
	decoy.set_meta("target", false)
	error_scene.get_node("%RiverLayer").add_child(decoy)
	error_scene.call("_move_waste", 0.01)
	_check(captured_result == 0, "Collecting a river decoy should fail at the configured error limit.")
	_check(captured_errors == 1, "River Cleaner should report decoy errors.")
	await _remove_scene(error_scene)

	var avoided_decoy_scene = await _instantiate_scene("res://scenes/game/mini_games/river_cleaner/river_cleaner.tscn")
	if avoided_decoy_scene == null:
		return
	var exiting_water_player: AudioStreamPlayer = avoided_decoy_scene.running_water_player
	var avoided_decoy := ColorRect.new()
	avoided_decoy.name = "Waste"
	avoided_decoy.size = Vector2(28, 28)
	avoided_decoy.position = Vector2(0, avoided_decoy_scene.get_node("%RiverLayer").size.y + 1.0)
	avoided_decoy.set_meta("target", false)
	avoided_decoy_scene.get_node("%RiverLayer").add_child(avoided_decoy)
	avoided_decoy_scene.call("_move_waste", 0.0)
	_check(avoided_decoy_scene.error_count == 0, "Letting a river decoy pass should not add an error.")
	_check(not avoided_decoy_scene.finished, "Avoiding a river decoy should not fail the mini-game.")
	await _remove_scene(avoided_decoy_scene)
	_check(
		not is_instance_valid(exiting_water_player) or not exiting_water_player.playing,
		"River Cleaner should stop its water ambience when the scene exits."
	)

	var missed_target_scene = await _instantiate_scene("res://scenes/game/mini_games/river_cleaner/river_cleaner.tscn")
	if missed_target_scene == null:
		return
	var missed_target := ColorRect.new()
	missed_target.name = "Waste"
	missed_target.size = Vector2(28, 28)
	missed_target.position = Vector2(0, missed_target_scene.get_node("%RiverLayer").size.y + 1.0)
	missed_target.set_meta("target", true)
	missed_target_scene.get_node("%RiverLayer").add_child(missed_target)
	missed_target_scene.call("_move_waste", 0.0)
	_check(missed_target_scene.error_count == 1, "Letting collectible waste pass should add an error.")
	await _remove_scene(missed_target_scene)

func _validate_pipe_puzzle() -> void:
	_reset_capture()
	var scene = await _instantiate_scene("res://scenes/game/mini_games/save_the_water/save_the_water.tscn")
	if scene == null:
		return
	scene.mini_game_finished.connect(_capture_mini_game_result)
	_check(scene.pipe_buttons[0].icon != null, "Save the Water should render the supplied source art.")
	_check(scene.pipe_buttons[1].icon != null, "Save the Water should render supplied pipe art.")
	var rotating_button: Button = scene.pipe_buttons[1]
	var cell_center_before: Vector2 = rotating_button.get_global_transform() * (rotating_button.size * 0.5)
	rotating_button.set_meta("rotation", 1)
	scene.call("_update_pipe_visual", rotating_button)
	var cell_center_after: Vector2 = rotating_button.get_global_transform() * (rotating_button.size * 0.5)
	_check(cell_center_before.is_equal_approx(cell_center_after), "Rotating a pipe should keep it centered in its grid cell.")
	for turns in range(4):
		rotating_button.set_meta("rotation", turns)
		scene.call("_update_pipe_visual", rotating_button)
		_check(
			is_equal_approx(rotating_button.rotation, float(turns % 2) * PI * 0.5),
			"Straight pipe visuals should match their logical orientation."
		)
	var elbow_button: Button = scene.pipe_buttons[3]
	for turns in range(4):
		elbow_button.set_meta("rotation", turns)
		scene.call("_update_pipe_visual", elbow_button)
		_check(
			is_equal_approx(elbow_button.rotation, float(turns) * PI * 0.5),
			"Elbow pipe visuals should match their logical orientation."
		)
	_check(not scene.call("_has_source_destination_path"), "Scrambled pipe grid should not start connected.")
	var path_indices: Array[int] = [1, 2, 3, 7, 11]
	for index in path_indices:
		scene.pipe_buttons[index].set_meta("rotation", 0)
		scene.call("_update_pipe_visual", scene.pipe_buttons[index])
	_check(scene.call("_has_source_destination_path"), "Correct pipe orientations should connect source to destination.")
	scene.call("_finish", true)
	_check(captured_result == 2, "Completing the pipe path quickly should resolve as AWESOME.")
	await _remove_scene(scene)

func _validate_bonus_balloon_lifetime() -> void:
	var scene = await _instantiate_scene("res://scenes/game/stages/stage_bonus.tscn")
	if scene == null:
		return
	scene.balloon_lifetime = 0.1
	scene.spawn_remaining = 100.0
	for existing_balloon in scene.get_node("%BalloonLayer").get_children():
		existing_balloon.queue_free()
	await process_frame
	scene.call("_spawn_balloon")
	var balloon: Button = scene.get_node("%BalloonLayer").get_child(0)
	_check(is_equal_approx(balloon.get_node("LifetimeTimer").wait_time, 0.1), "Spawned balloons should use the configured lifetime.")
	await create_timer(0.2).timeout
	await process_frame
	_check(scene.get_node("%BalloonLayer").get_child_count() == 0, "Expired balloons should despawn.")
	_check(scene.bonus_points == 0, "Expired balloons should not award bonus points.")
	await _remove_scene(scene)

func _validate_scene_loads() -> void:
	var scene_paths: Array[String] = [
		"res://scenes/opening/opening.tscn",
		"res://scenes/menus/main_menu/main_menu.tscn",
		"res://scenes/menus/level_select_menu/level_select_menu.tscn",
		"res://scenes/game/levels/level_0.tscn",
		"res://scenes/game/levels/level_1.tscn",
		"res://scenes/game/levels/level_2.tscn",
		"res://scenes/game/levels/level_3.tscn",
		"res://scenes/game/mini_games/trash_collector/trash_collector.tscn",
		"res://scenes/game/mini_games/waste_sorting/waste_sorting.tscn",
		"res://scenes/game/mini_games/drain_cleaner/drain_cleaner.tscn",
		"res://scenes/game/mini_games/river_cleaner/river_cleaner.tscn",
		"res://scenes/game/mini_games/save_the_water/save_the_water.tscn",
		"res://scenes/game/stages/stage_bonus.tscn",
	]
	for path in scene_paths:
		var packed_scene: PackedScene = load(path)
		_check(packed_scene != null, "Scene should load: %s" % path)
	var bonus_scene := load("res://scenes/game/stages/stage_bonus.tscn") as PackedScene
	if bonus_scene:
		var bonus_instance := bonus_scene.instantiate()
		var bonus_background := bonus_instance.get_node("Background") as CanvasItem
		_check(
			bonus_background.z_index > 1 and not bonus_background.z_as_relative,
			"Bonus background should draw above the building tiles."
		)
		bonus_instance.free()
