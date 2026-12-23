extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")
const BOSS_SCENE: PackedScene = preload("res://scenes/boss.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/pickup.tscn")
const PROJECTILE_SCRIPT = preload("res://scripts/projectile.gd")
const NPC_SCENE: PackedScene = preload("res://scenes/npc.tscn")
const ALLY_SCENE: PackedScene = preload("res://scenes/companion.tscn")

const FLOOR_Y: float = 530.0
# A stage is a long, continuous 12,800-world-unit side-scroll (ten 1280px screens).
# Most of the stage is combat/traversal; the final quarter is an explorable safe pocket.
const SECTION_WIDTH: float = 12800.0
const COMBAT_GATE_OFFSET: float = 9600.0
const SAFE_ENTRY_OFFSET: float = 10000.0
const COMPANION_OFFSET: float = 10450.0
const WORKBENCH_OFFSET: float = 11000.0
const TERMINAL_OFFSET: float = 11700.0
const EXIT_CONSOLE_OFFSET: float = 12400.0
const POCKET_GATE_OFFSET: float = 12680.0
const SECTION_TRANSITION_OFFSET: float = 12750.0
const WORLD_RIGHT_LIMIT: float = SECTION_WIDTH * 40.0 + 1000.0

const EARTH_CREW: Array[String] = ["veteran", "alex", "mira", "mara"]
const SPACE_CREW: Array[String] = ["kael", "ren", "veyr", "nyx"]
const CHARACTER_NAMES: Dictionary = {
	"veteran": "THE VETERAN", "alex": "ALEX", "kael": "KAEL", "ren": "REN",
	"veyr": "VEYR", "mira": "MIRA", "nyx": "NYX", "mara": "MARA"
}

var routes: Dictionary = {}
var dialogue_data: Dictionary = {}
var opening_data: Dictionary = {}
var opening_scenes: Array[Dictionary] = []
var intro_active: bool = false
var intro_scene_index: int = 0
var intro_line_index: int = 0
var intro_visual: String = "city"
var intro_anim_time: float = 0.0
var world_anim_time: float = 0.0
var stage_card_layer: CanvasLayer
var stage_card_timer: float = 0.0
var stage_card_panel: ColorRect
var intro_layer: CanvasLayer
var intro_title_label: Label
var intro_place_label: Label
var intro_caption_label: Label
var intro_speaker_label: Label
var intro_text_label: Label
var intro_hint_label: Label
var campaign_id: String = "earth"
var player_character_id: String = "veteran"
var stage_number: int = 1
# The campaign plays in alternating order: Earth 1, Space 1, Earth 2, Space 2 ...
var earth_stage_number: int = 1
var space_stage_number: int = 1
var global_stage_index: int = 1
var human_player_count: int = 1
var human_seats: Array[Dictionary] = []
var crew_seat_turns: Dictionary = {"earth": 0, "space": 0}
var guest_seat_turn: int = 0
var active_player_number: int = 1
var active_control_is_guest: bool = false
var current_stage: Dictionary = {}
var section_origin: float = 0.0
var current_phase: String = "MENU"
var boss_defeated: bool = false
var next_exit_unlocked: bool = false
var dialogue_active: bool = false
var dialogue_kind: String = ""
var dialogue_lines: Array[Dictionary] = []
var dialogue_index: int = 0
var refuge_dialogue_seen: bool = false
var action_dialogue_seen: Dictionary = {}
var gate_nodes: Dictionary = {}
var generated_sections: Array[Dictionary] = []
var companion_nodes: Array[WorldNpc] = []
var combat_allies: Array[SquadCompanion] = []
var player: PlayerController
var boss: SectorBoss
var enemy_defeat_count: int = 0
var final_boss_phase: int = 0
var ending_finished: bool = false
var ending_dialogue_lines: Array[Dictionary] = []
var family_epilogue_lines: Array[Dictionary] = []
var final_card_layer: CanvasLayer
var main_menu_layer: CanvasLayer
var player_count_picker: OptionButton
var player_slot_pickers: Array[OptionButton] = []
var menu_error_label: Label
var pass_handoff_layer: CanvasLayer
var pass_handoff_active: bool = false
var hud: CanvasLayer
var phase_label: Label
var stats_label: Label
var resources_label: Label
var help_label: Label
var status_label: Label
var objective_label: Label
var boss_label: Label
var dialogue_panel: ColorRect
var dialogue_speaker: Label
var dialogue_text: Label
var radio_panel: ColorRect
var radio_label: Label
var ambient_radio_lines: Array[Dictionary] = []
var ambient_radio_index: int = 0
var ambient_radio_timer: float = 0.0
var workbench_panel: ColorRect
var workbench_inventory_label: Label
var interaction_prompt: Label
var vehicle_health_label: Label
var stage_progress_bar: ProgressBar
var vehicle_lane: float = 0.0
var stage_wave_index: int = 0
var wave_gate_remaining: Dictionary = {}
const WAVE_TRIGGER_OFFSETS: Array[float] = [1250.0, 2500.0, 3750.0, 5000.0, 6250.0, 7500.0, 8300.0]

func _ready() -> void:
	routes = _load_json("res://data/campaign_routes.json")
	dialogue_data = _load_json("res://data/stage_dialogue.json")
	opening_data = _load_json("res://data/opening_sequence.json")
	_create_main_menu()

func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Missing data file: %s" % path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Could not open data file: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		return parsed as Dictionary
	push_error("Invalid JSON object in %s" % path)
	return {}

func _create_main_menu() -> void:
	main_menu_layer = CanvasLayer.new()
	main_menu_layer.name = "CampaignSelect"
	add_child(main_menu_layer)
	var background := ColorRect.new()
	background.color = Color("#08121f")
	background.position = Vector2.ZERO
	background.size = Vector2(1280, 720)
	main_menu_layer.add_child(background)
	var art := ColorRect.new()
	art.color = Color("#11273a")
	art.position = Vector2(640, 0)
	art.size = Vector2(640, 720)
	main_menu_layer.add_child(art)
	for i in range(9):
		var tower := ColorRect.new()
		tower.color = Color("#1a3547")
		tower.position = Vector2(670 + i * 72, 130 + (i % 3) * 42)
		tower.size = Vector2(42, 450 - (i % 3) * 30)
		main_menu_layer.add_child(tower)
	var moon := ColorRect.new()
	moon.color = Color("#2e566b")
	moon.position = Vector2(1000, 95)
	moon.size = Vector2(78, 78)
	main_menu_layer.add_child(moon)

	_make_label(main_menu_layer, "THE EIGHT", Vector2(52, 36), Vector2(520, 58), 40, Color("#83e8dc"))
	_make_label(main_menu_layer, "FRACTURE OF TOMORROW", Vector2(56, 91), Vector2(520, 36), 23, Color("#f1cf80"))
	_make_label(main_menu_layer, "Eight people pulled from different points in time.\nTwo crews. Forty connected stages. One broken timeline.", Vector2(56, 139), Vector2(530, 68), 17, Color("#e7edf4"))
	_make_label(main_menu_layer, "PASS-AND-PLAY ROSTER  |  1–4 PLAYERS", Vector2(56, 226), Vector2(530, 25), 15, Color("#83e8dc"))
	_make_label(main_menu_layer, "Choose a hero for each human seat. Characters can be split\nbetween Earth and Space in any combination.", Vector2(56, 252), Vector2(530, 48), 13, Color("#9db4c5"))

	player_count_picker = OptionButton.new()
	player_count_picker.position = Vector2(56, 306)
	player_count_picker.size = Vector2(490, 34)
	player_count_picker.add_theme_font_size_override("font_size", 14)
	for count in range(1, 5):
		player_count_picker.add_item("%d human player%s" % [count, "" if count == 1 else "s"])
	player_count_picker.select(0)
	player_count_picker.item_selected.connect(_on_player_count_selected)
	main_menu_layer.add_child(player_count_picker)

	var roster_ids: Array[String] = ["veteran", "alex", "kael", "ren", "veyr", "mira", "nyx", "mara"]
	var roster_labels: Array[String] = ["Veteran — Earth", "Alex — Earth", "Kael — Space", "Ren — Space", "Veyr — Space", "Mira — Earth", "Nyx — Space", "Mara — Earth"]
	var defaults: Array[String] = ["veteran", "alex", "mira", "mara"]
	player_slot_pickers.clear()
	for seat in range(4):
		_make_label(main_menu_layer, "P%d" % (seat + 1), Vector2(58, 350 + seat * 42), Vector2(70, 30), 14, Color("#f1cf80"))
		var picker := OptionButton.new()
		picker.position = Vector2(126, 346 + seat * 42)
		picker.size = Vector2(420, 34)
		picker.add_theme_font_size_override("font_size", 13)
		for roster_index in range(roster_ids.size()):
			picker.add_item(roster_labels[roster_index])
			picker.set_item_metadata(picker.get_item_count() - 1, roster_ids[roster_index])
		picker.select(roster_ids.find(defaults[seat]))
		main_menu_layer.add_child(picker)
		player_slot_pickers.append(picker)
	_on_player_count_selected(0)

	var start_button := Button.new()
	start_button.text = "START CAMPAIGN"
	start_button.position = Vector2(56, 520)
	start_button.size = Vector2(490, 44)
	start_button.add_theme_font_size_override("font_size", 18)
	start_button.pressed.connect(_on_start_pressed)
	main_menu_layer.add_child(start_button)
	menu_error_label = _make_label(main_menu_layer, "", Vector2(56, 568), Vector2(530, 24), 12, Color("#ff9288"))
	_make_label(main_menu_layer, "Turn order: Earth 1 → Space 1 → Earth 2 → Space 2 …\nOne human seat controls a hero each stage; the other three crew members use squad AI.\nIf a crew has no assigned seats, a guest turn controls that crew’s lead hero.", Vector2(56, 595), Vector2(560, 88), 12, Color("#a9bfcb"))
	_make_label(main_menu_layer, "CURRENT DESIGN TARGET", Vector2(674, 544), Vector2(500, 24), 14, Color("#83e8dc"))
	_make_label(main_menu_layer, "5 min action + 5 min scavenging/crafting + 2–5 min\ncharacter development. Finite resources. Every hero uses\nguns and melee. No black-screen level breaks.", Vector2(674, 574), Vector2(550, 78), 16, Color("#d6e2ea"))
	_make_label(main_menu_layer, "Prototype 1.5 — cinematic pixel-art staging, parallax layers, vertical combat, AI squad\ncompanions, up to four pass-and-play seats, alternating crews.", Vector2(674, 660), Vector2(570, 44), 12, Color("#7f97aa"))

func _on_player_count_selected(index: int) -> void:
	human_player_count = clampi(index + 1, 1, 4)
	for seat_index in range(player_slot_pickers.size()):
		var picker: OptionButton = player_slot_pickers[seat_index]
		picker.disabled = seat_index >= human_player_count
		picker.modulate = Color(1, 1, 1, 1) if seat_index < human_player_count else Color(0.45, 0.52, 0.58, 0.65)
	if menu_error_label != null:
		menu_error_label.text = ""

func _on_start_pressed() -> void:
	human_seats.clear()
	var used_characters: Array[String] = []
	for seat_index in range(human_player_count):
		var picker: OptionButton = player_slot_pickers[seat_index]
		var character_id: String = str(picker.get_item_metadata(picker.selected))
		if used_characters.has(character_id):
			menu_error_label.text = "Each seat needs a different hero. Change duplicate selections before starting."
			return
		used_characters.append(character_id)
		human_seats.append({
			"player_number": seat_index + 1,
			"character_id": character_id,
			"home_crew": "earth" if EARTH_CREW.has(character_id) else "space"
		})
	campaign_id = "earth"
	player_character_id = "veteran"
	if main_menu_layer != null:
		main_menu_layer.queue_free()
	main_menu_layer = null
	_start_opening_sequence()

func _start_opening_sequence() -> void:
	opening_scenes.clear()
	for scene_value in opening_data.get("scenes", []):
		if scene_value is Dictionary:
			opening_scenes.append(scene_value as Dictionary)
	if opening_scenes.is_empty():
		_start_campaign()
		return
	intro_scene_index = 0
	intro_line_index = 0
	intro_active = true
	intro_layer = CanvasLayer.new()
	intro_layer.name = "PixelArtOpeningSequence"
	intro_layer.layer = 10
	add_child(intro_layer)
	var caption_border := ColorRect.new()
	caption_border.name = "CinematicCaptionBorder"
	caption_border.position = Vector2(18, 548)
	caption_border.size = Vector2(1244, 158)
	caption_border.color = Color("#5bb5c3")
	intro_layer.add_child(caption_border)
	var lower_panel := ColorRect.new()
	lower_panel.name = "CinematicCaptionPanel"
	lower_panel.position = Vector2(21, 551)
	lower_panel.size = Vector2(1238, 152)
	lower_panel.color = Color(0.012, 0.021, 0.036, 0.93)
	intro_layer.add_child(lower_panel)
	intro_title_label = _make_label(intro_layer, "", Vector2(28, 17), Vector2(1000, 29), 20, Color("#83e8dc"))
	intro_place_label = _make_label(intro_layer, "", Vector2(30, 46), Vector2(1180, 21), 12, Color("#f1cf80"))
	intro_caption_label = _make_label(intro_layer, "", Vector2(38, 558), Vector2(1190, 25), 11, Color("#9db4c5"))
	intro_speaker_label = _make_label(intro_layer, "", Vector2(38, 583), Vector2(1190, 23), 15, Color("#83e8dc"))
	intro_text_label = _make_label(intro_layer, "", Vector2(38, 608), Vector2(1190, 55), 17, Color("#edf2f4"))
	intro_hint_label = _make_label(intro_layer, "", Vector2(38, 681), Vector2(760, 17), 10, Color("#8fa6b8"))
	var next_button := Button.new()
	next_button.text = "CONTINUE [ENTER]"
	next_button.position = Vector2(882, 668)
	next_button.size = Vector2(164, 30)
	next_button.pressed.connect(_advance_intro)
	intro_layer.add_child(next_button)
	var skip_button := Button.new()
	skip_button.text = "SKIP TO GAMEPLAY"
	skip_button.position = Vector2(1054, 668)
	skip_button.size = Vector2(204, 30)
	skip_button.pressed.connect(_finish_intro)
	intro_layer.add_child(skip_button)
	intro_anim_time = 0.0
	_show_intro_line()

func _show_intro_line() -> void:
	if intro_scene_index < 0 or intro_scene_index >= opening_scenes.size():
		_finish_intro()
		return
	var scene_data: Dictionary = opening_scenes[intro_scene_index]
	intro_visual = str(scene_data.get("visual", "city"))
	var lines: Array = scene_data.get("lines", [])
	if lines.is_empty():
		_skip_intro_scene()
		return
	intro_line_index = clampi(intro_line_index, 0, lines.size() - 1)
	var line: Dictionary = lines[intro_line_index] as Dictionary
	intro_title_label.text = "%02d / %02d    %s" % [intro_scene_index + 1, opening_scenes.size(), str(scene_data.get("title", "OPENING"))]
	intro_place_label.text = "%s   |   %s" % [str(scene_data.get("place", "")), str(scene_data.get("time", ""))]
	intro_caption_label.text = str(scene_data.get("caption", "All cinematic scenes use 2D pixel art."))
	intro_speaker_label.text = str(line.get("speaker", "NARRATION"))
	intro_text_label.text = str(line.get("text", ""))
	intro_hint_label.text = "ENTER / SPACE: continue   ESC: skip this beat   SKIP TO GAMEPLAY: skip all   •   2D PIXEL-ART CUTSCENE"
	queue_redraw()

func _advance_intro() -> void:
	if not intro_active or intro_scene_index >= opening_scenes.size():
		return
	var scene_data: Dictionary = opening_scenes[intro_scene_index]
	var lines: Array = scene_data.get("lines", [])
	if intro_line_index + 1 < lines.size():
		intro_line_index += 1
		_show_intro_line()
		return
	intro_scene_index += 1
	intro_line_index = 0
	if intro_scene_index >= opening_scenes.size():
		_finish_intro()
	else:
		_show_intro_line()

func _skip_intro_scene() -> void:
	if not intro_active:
		return
	intro_scene_index += 1
	intro_line_index = 0
	if intro_scene_index >= opening_scenes.size():
		_finish_intro()
	else:
		_show_intro_line()

func _finish_intro() -> void:
	if not intro_active:
		return
	intro_active = false
	if is_instance_valid(intro_layer):
		intro_layer.queue_free()
	intro_layer = null
	queue_redraw()
	_start_campaign()

func _start_campaign() -> void:
	campaign_id = "earth"
	stage_number = 1
	earth_stage_number = 1
	space_stage_number = 1
	global_stage_index = 1
	section_origin = 0.0
	crew_seat_turns = {"earth": 0, "space": 0}
	guest_seat_turn = 0
	active_player_number = 1
	active_control_is_guest = false
	generated_sections.clear()
	gate_nodes.clear()
	refuge_dialogue_seen = false
	ending_finished = false
	action_dialogue_seen.clear()
	enemy_defeat_count = 0
	ending_dialogue_lines.clear()
	family_epilogue_lines.clear()
	var raw_ending: Array = dialogue_data.get("ending_dialogue", [])
	for line_index in range(mini(raw_ending.size(), 37)):
		var ending_line: Variant = raw_ending[line_index]
		if ending_line is Dictionary:
			ending_dialogue_lines.append(ending_line as Dictionary)
	for line_index in range(37, mini(raw_ending.size(), 42)):
		var family_line: Variant = raw_ending[line_index]
		if family_line is Dictionary:
			family_epilogue_lines.append(family_line as Dictionary)
	current_phase = "COMBAT"
	_create_hud()
	_create_player()
	_build_stage(1, true)
	_refresh_phase_ui()
	player._show_status("Aegis 2036 - %s route. The rear route seals after each refuge." % campaign_id.to_upper())
	if human_player_count > 1:
		_show_pass_handoff("PLAYER %d STARTS THE CAMPAIGN" % active_player_number, "%s controls %s | %s stage %02d: %s" % ["PLAYER %d" % active_player_number, str(CHARACTER_NAMES.get(player_character_id, player_character_id.to_upper())), campaign_id.to_upper(), stage_number, str(current_stage.get("title", "Opening Stage"))])

func _create_player() -> void:
	player = PLAYER_SCENE.instantiate() as PlayerController
	player.name = "Player"
	player.global_position = Vector2(100.0, FLOOR_Y)
	player.set_checkpoint(Vector2(100.0, FLOOR_Y))
	player.add_to_group("player")
	add_child(player)
	player.configure_character(player_character_id)
	player.interact_requested.connect(_on_player_interact)
	var camera := player.get_node_or_null("Camera2D") as Camera2D
	if camera != null:
		camera.limit_left = -100
		camera.limit_right = int(WORLD_RIGHT_LIMIT)
		camera.limit_top = -300
		camera.limit_bottom = 850
		camera.position_smoothing_enabled = true
		camera.position_smoothing_speed = 9.0

func _crew_for_character(character_id: String) -> String:
	return "earth" if EARTH_CREW.has(character_id) else "space"

func _choose_controller_for_stage(crew_id: String) -> String:
	# Each crew rotates through its assigned human seats on its own stages. If a crew has no
	# assigned seat, a guest player temporarily controls that crew's lead hero for the stage.
	var matching_seats: Array[Dictionary] = []
	for seat in human_seats:
		if str(seat.get("home_crew", "earth")) == crew_id:
			matching_seats.append(seat)
	if not matching_seats.is_empty():
		var seat_turn: int = int(crew_seat_turns.get(crew_id, 0))
		var selected_seat: Dictionary = matching_seats[seat_turn % matching_seats.size()]
		crew_seat_turns[crew_id] = seat_turn + 1
		active_player_number = int(selected_seat.get("player_number", 1))
		active_control_is_guest = false
		return str(selected_seat.get("character_id", "veteran"))
	active_player_number = (guest_seat_turn % maxi(1, human_seats.size())) + 1
	guest_seat_turn += 1
	active_control_is_guest = true
	return "veteran" if crew_id == "earth" else "kael"

func _stage_gate_id(prefix: String) -> String:
	return "%s_%s_%02d" % [campaign_id, prefix, stage_number]

func _spawn_combat_allies() -> void:
	for old_ally in combat_allies:
		if is_instance_valid(old_ally):
			old_ally.queue_free()
	combat_allies.clear()
	var crew: Array[String] = EARTH_CREW if campaign_id == "earth" else SPACE_CREW
	var slot: int = 0
	for character_id in crew:
		if character_id == player_character_id:
			continue
		var ally := ALLY_SCENE.instantiate() as SquadCompanion
		ally.character_id = character_id
		ally.follow_slot = slot
		ally.global_position = player.global_position + Vector2(-45.0 * float(slot + 1), 0.0)
		var stage_type: String = str(current_stage.get("type", "city"))
		ally.set_mounted_support(stage_type in ["road", "flying", "flight_out"], slot)
		add_child(ally)
		combat_allies.append(ally)
		slot += 1
	player._show_status("PASS-AND-PLAY: Player %d controls %s on %s stage %d%s. The other three crew members are computer squad AI." % [active_player_number, str(CHARACTER_NAMES.get(player_character_id, player_character_id.to_upper())), crew_id_to_label(campaign_id), stage_number, " (guest turn)" if active_control_is_guest else ""])

func crew_id_to_label(crew_id: String) -> String:
	return "EARTH" if crew_id == "earth" else "SPACE"

func _build_stage(new_stage_number: int, initial: bool = false) -> void:
	var campaign_stages: Array = routes.get(campaign_id, [])
	if new_stage_number < 1 or new_stage_number > campaign_stages.size():
		return
	stage_number = new_stage_number
	current_stage = campaign_stages[stage_number - 1] as Dictionary
	section_origin = float(global_stage_index - 1) * SECTION_WIDTH
	player_character_id = _choose_controller_for_stage(campaign_id)
	if player != null and is_instance_valid(player):
		player.configure_character(player_character_id)
	current_phase = "COMBAT"
	boss_defeated = false
	next_exit_unlocked = false
	refuge_dialogue_seen = false
	final_boss_phase = 0
	stage_wave_index = 0
	wave_gate_remaining.clear()
	var stage_type: String = str(current_stage.get("type", "city"))
	generated_sections.append({"origin": section_origin, "stage": stage_number, "type": stage_type, "title": str(current_stage.get("title", "Unknown")), "campaign": campaign_id})
	_add_section_floor(section_origin, stage_type)
	_add_section_platforms(section_origin, stage_type)
	_create_gate(_stage_gate_id("combat"), section_origin + COMBAT_GATE_OFFSET, false, Color("#d86658"))
	if not (campaign_id == "space" and stage_number == 20):
		_create_gate(_stage_gate_id("pocket"), section_origin + POCKET_GATE_OFFSET, false, Color("#d6b66f"))
	_spawn_stage_enemies(section_origin, stage_type)
	_spawn_stage_supplies(section_origin, stage_type)
	_spawn_boss_for_stage()
	_spawn_stage_companions(section_origin)
	if stage_type == "road":
		player.set_mounted_mode(true, "vehicle")
		player.global_position.y = FLOOR_Y
		vehicle_lane = FLOOR_Y
	elif stage_type == "flying" or stage_type == "flight_out":
		player.set_mounted_mode(true, "flight")
		player.global_position.y = FLOOR_Y - 10.0
		vehicle_lane = player.global_position.y
	else:
		player.set_mounted_mode(false)
	if initial:
		player.global_position = Vector2(section_origin + 100.0, FLOOR_Y)
	else:
		# The player remains in the same world coordinates and runs through the open bulkhead.
		player.global_position.y = FLOOR_Y if stage_type == "road" else (FLOOR_Y - 10.0 if stage_type in ["flying", "flight_out"] else FLOOR_Y)
	player.facing = 1
	player.set_checkpoint(Vector2(section_origin + 80.0, FLOOR_Y))
	_spawn_combat_allies()
	_refresh_phase_ui()
	queue_redraw()
	var stage_dialogue: Dictionary = _dialogue_for_stage(stage_number)
	var action_lines: Array = stage_dialogue.get("action_dialogue", [])
	var key: String = "%s_%02d" % [campaign_id, stage_number]
	if not action_dialogue_seen.has(key) and not action_lines.is_empty():
		action_dialogue_seen[key] = true
		_start_ambient_radio(action_lines)
	_show_stage_title_card()

func _add_section_floor(origin: float, stage_type: String) -> void:
	var floor_color: Color = Color("#263441")
	if stage_type == "jungle":
		floor_color = Color("#283d32")
	elif stage_type == "road":
		floor_color = Color("#343d45")
	elif stage_type in ["alien_base", "major_ship", "mothership", "fleet_jump"]:
		floor_color = Color("#26313f")
	elif stage_type in ["flying", "flight_out", "asteroid"]:
		floor_color = Color("#1e3444")

	var platformer_stage: bool = not (stage_type in ["road", "flying", "flight_out"])
	if not platformer_stage:
		_add_floor_segment(Rect2(origin - 90.0, FLOOR_Y, SECTION_WIDTH + 200.0, 190.0), floor_color)
		return

	# Main ground has four visible cut-throughs. Each leads to an underground combat lane,
	# so the player can take the high route, drop below the surface, fight there, and climb out.
	var gap_centers: Array[float] = [1650.0, 3900.0, 6150.0, 8350.0]
	var gap_half_width: float = 64.0
	var cursor: float = origin - 90.0
	for gap_center in gap_centers:
		var gap_left: float = origin + gap_center - gap_half_width
		if gap_left > cursor:
			_add_floor_segment(Rect2(cursor, FLOOR_Y, gap_left - cursor, 190.0), floor_color)
		cursor = origin + gap_center + gap_half_width
		# AI teammates use these markers to find a real route down to the lower tunnel.
		var lane_entry := Node2D.new()
		lane_entry.name = "LowerLaneEntry"
		lane_entry.position = Vector2(origin + gap_center, FLOOR_Y)
		lane_entry.add_to_group("lane_openings")
		add_child(lane_entry)
	_add_floor_segment(Rect2(cursor, FLOOR_Y, origin + SECTION_WIDTH + 110.0 - cursor, 190.0), floor_color)
	# Underfloor tunnel: reachable through the surface gaps; a double jump and ledge steps
	# allow the player to return to the main route. The surface collider is deliberately thin.
	_add_platform(Rect2(origin + 90.0, 615.0, SECTION_WIDTH - 180.0, 18.0), Color("#313b49"))
	for gap_center in gap_centers:
		var gx: float = origin + gap_center
		_add_platform(Rect2(gx - 150.0, 575.0, 70.0, 14.0), Color("#3b4b57"))
		_add_platform(Rect2(gx + 80.0, 575.0, 70.0, 14.0), Color("#3b4b57"))

func _add_floor_segment(rect: Rect2, color: Color) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(rect.size.x, 24.0)
	shape_node.shape = shape
	shape_node.position = Vector2(rect.size.x * 0.5, 12.0)
	body.add_child(shape_node)
	body.position = rect.position
	add_child(body)
	# A shallow ground slab leaves a visually readable void for the underfloor tunnel.
	var visual := Polygon2D.new()
	visual.polygon = PackedVector2Array([Vector2.ZERO, Vector2(rect.size.x, 0), Vector2(rect.size.x, 50), Vector2(0, 50)])
	visual.position = rect.position
	visual.color = color
	add_child(visual)
	var trim := Line2D.new()
	trim.points = PackedVector2Array([Vector2(rect.position.x, rect.position.y), Vector2(rect.position.x + rect.size.x, rect.position.y)])
	trim.width = 3.0
	trim.default_color = Color("#86a2a6")
	add_child(trim)

func _add_section_platforms(origin: float, stage_type: String) -> void:
	if stage_type in ["road", "flying", "flight_out"]:
		return
	var platform_color: Color = Color("#48535a")
	if stage_type == "jungle":
		platform_color = Color("#526847")
	elif stage_type in ["alien_base", "major_ship", "mothership", "fleet_jump"]:
		platform_color = Color("#46616b")
	elif stage_type == "asteroid":
		platform_color = Color("#4c5064")
	# A connected set of ledges creates vertical combat lanes. Double jump makes the upper
	# ledges reachable; players can also drop off their edges to return to the main land.
	for i in range(22):
		var px: float = origin + 480.0 + float(i) * 425.0
		var y_options: Array[float] = [425.0, 390.0, 455.0, 365.0, 435.0, 405.0]
		var py: float = y_options[(i + stage_number) % y_options.size()]
		var width: float = 170.0 + float((i * 7 + stage_number) % 4) * 22.0
		_add_platform(Rect2(px, py, width, 16.0), platform_color)
		# Short step ledges make climbing the higher layer a deliberate route, not a pixel-perfect jump.
		if i % 3 == 1:
			_add_platform(Rect2(px + width - 24.0, py - 46.0, 92.0, 14.0), platform_color.lightened(0.08))

func _add_platform(rect: Rect2, color: Color) -> void:
	var body := StaticBody2D.new()
	# Layer 4 is reserved for traversable platforms. Player/AI/enemy bodies collide
	# with this layer, while projectile raycasts intentionally ignore it so shots can
	# travel through ledges and hit enemies on another vertical lane.
	body.collision_layer = 8
	body.collision_mask = 0
	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	shape_node.shape = shape
	shape_node.one_way_collision = true
	shape_node.position = rect.position + rect.size / 2.0
	body.add_child(shape_node)
	add_child(body)
	var visual := Polygon2D.new()
	visual.polygon = PackedVector2Array([Vector2.ZERO, Vector2(rect.size.x, 0), rect.size, Vector2(0, rect.size.y)])
	visual.position = rect.position
	visual.color = color
	add_child(visual)
	# Bright top lip and a dark underside make the ledge readable against layered backgrounds.
	var top_color: Color = Color("#91b879") if color.g > color.r * 1.12 else (Color("#72c2cc") if color.b > color.r * 1.08 else Color("#a7b9be"))
	var top_lip := Polygon2D.new()
	top_lip.polygon = PackedVector2Array([Vector2.ZERO, Vector2(rect.size.x, 0), Vector2(rect.size.x, 3), Vector2(0, 3)])
	top_lip.position = rect.position
	top_lip.color = top_color
	add_child(top_lip)
	var underside := Polygon2D.new()
	underside.polygon = PackedVector2Array([Vector2(0, rect.size.y - 3), Vector2(rect.size.x, rect.size.y - 3), rect.size, Vector2(0, rect.size.y)])
	underside.position = rect.position
	underside.color = color.darkened(0.32)
	add_child(underside)
	var trim := Line2D.new()
	trim.points = PackedVector2Array([Vector2(rect.position.x, rect.position.y), Vector2(rect.position.x + rect.size.x, rect.position.y)])
	trim.width = 2.0
	trim.default_color = top_color.lightened(0.12)
	add_child(trim)

func _create_gate(gate_id: String, x: float, starts_open: bool, color: Color, gate_height: float = 156.0) -> void:
	var body := StaticBody2D.new()
	body.name = "%s_Gate" % gate_id
	body.position = Vector2(x, FLOOR_Y)
	body.collision_layer = 1
	body.collision_mask = 0
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(28.0, gate_height)
	collision.shape = shape
	collision.position = Vector2(0.0, -gate_height * 0.5)
	collision.disabled = starts_open
	body.add_child(collision)
	var visual := Polygon2D.new()
	visual.polygon = PackedVector2Array([Vector2(-14, -gate_height), Vector2(14, -gate_height), Vector2(14, 0), Vector2(-14, 0)])
	visual.color = color
	visual.visible = not starts_open
	body.add_child(visual)
	add_child(body)
	gate_nodes[gate_id] = {"collision": collision, "visual": visual, "x": x}

func _set_gate_open(gate_id: String, is_open: bool) -> void:
	if not gate_nodes.has(gate_id):
		return
	var gate: Dictionary = gate_nodes[gate_id]
	var collision: CollisionShape2D = gate["collision"] as CollisionShape2D
	var visual: Polygon2D = gate["visual"] as Polygon2D
	collision.set_deferred("disabled", is_open)
	visual.visible = not is_open

func _spawn_stage_enemies(origin: float, stage_type: String) -> void:
	# A first line of defenders creates immediate combat. Additional squads are triggered as
	# the player advances, so enemies are encountered across the whole long stage rather than
	# appearing as a tiny cluster beside the starting point.
	var count: int = 10 + mini(int((stage_number - 1) / 5), 3)
	var last_x: float = origin + 8700.0
	var first_x: float = origin + 360.0
	var spacing: float = (last_x - first_x) / float(maxi(1, count - 1))
	for i in range(count):
		var x: float = first_x + float(i) * spacing
		_spawn_enemy_at(x, stage_type, i)

func _spawn_enemy_at(x: float, stage_type: String, index: int) -> EnemyUnit:
	var enemy := ENEMY_SCENE.instantiate() as EnemyUnit
	var spawn_y: float = FLOOR_Y
	var platformer_stage: bool = not (stage_type in ["road", "flying", "flight_out"])
	if platformer_stage and index % 4 == 1:
		spawn_y = 400.0 if index % 3 == 1 else 430.0
		var ledge_color: Color = Color("#48535a")
		if stage_type == "jungle":
			ledge_color = Color("#526847")
		elif stage_type in ["alien_base", "major_ship", "mothership", "fleet_jump"]:
			ledge_color = Color("#46616b")
		_add_platform(Rect2(x - 95.0, spawn_y, 190.0, 16.0), ledge_color)
	elif platformer_stage and index % 4 == 3:
		spawn_y = 615.0
	enemy.global_position = Vector2(x, spawn_y)
	enemy.patrol_range = 70.0 + float(stage_number % 4) * 16.0
	if platformer_stage and index % 4 == 1:
		enemy.patrol_range = 62.0
	# Keep health roughly stable. Difficulty primarily increases through better dodging,
	# more complex squad spacing and timing, not simply damage-sponge enemies.
	enemy.max_health = 46 + mini(stage_number, 6) * 2
	enemy.move_speed = 38.0 + float(mini(stage_number, 10)) * 2.0
	enemy.dodge_skill = clampf(0.14 + float(stage_number - 1) * 0.025, 0.14, 0.62)
	if index % 5 == 2:
		enemy.combat_role = "skirmisher"
		enemy.move_speed *= 1.18
	elif index % 5 == 4:
		enemy.combat_role = "raider"
		enemy.move_speed *= 1.12
	else:
		enemy.combat_role = "rifle"
	enemy.enemy_style = "plant" if stage_type == "jungle" else ("drone" if stage_type in ["flying", "flight_out", "asteroid"] else "alien")
	enemy.defeated.connect(_on_enemy_defeated)
	add_child(enemy)
	return enemy

func spawn_projectile(origin: Vector2, aim_direction: Vector2, speed: float, damage: int, faction: String, shooter: Node, tint: Color) -> void:
	# All characters, enemies and bosses use the same visible projectile system.
	var projectile := PROJECTILE_SCRIPT.new() as Node2D
	if projectile == null:
		push_error("Could not instantiate the projectile script")
		return
	add_child(projectile)
	projectile.call("setup", origin, aim_direction, speed, damage, faction, shooter, tint)

func _spawn_stage_supplies(origin: float, stage_type: String) -> void:
	# Finite combat-lane caches are spread across the long route, not clustered near spawn.
	spawn_pickup("human_ammo", 6, Vector2(origin + 780.0, 496.0))
	spawn_pickup("scrap", 2, Vector2(origin + 1450.0, 496.0))
	spawn_pickup("human_ammo", 6, Vector2(origin + 2250.0, 496.0))
	spawn_pickup("ammo_components", 1, Vector2(origin + 3150.0, 496.0))
	if stage_number % 2 == 1:
		spawn_pickup("human_ammo", 6, Vector2(origin + 3500.0, 496.0))
	if stage_number % 3 != 0:
		spawn_pickup("scrap", 2, Vector2(origin + 4450.0, 496.0))
	spawn_pickup("human_ammo", 6, Vector2(origin + 4750.0, 496.0))
	if stage_number % 4 == 1:
		spawn_pickup("medkit", 1, Vector2(origin + 5550.0, 496.0))
	spawn_pickup("human_ammo", 6, Vector2(origin + 6000.0, 496.0))
	spawn_pickup("scrap", 2, Vector2(origin + 6900.0, 496.0))
	spawn_pickup("human_ammo", 6, Vector2(origin + 7200.0, 496.0))
	spawn_pickup("human_ammo", 6, Vector2(origin + 8500.0, 496.0))
	# Safe-pocket cache: finite and placed near the locations where it is used.
	spawn_pickup("scrap", 3 if stage_number == 1 else 1 + (stage_number % 2), Vector2(origin + SAFE_ENTRY_OFFSET + 100.0, 496.0))
	spawn_pickup("ammo_components", 1, Vector2(origin + COMPANION_OFFSET + 90.0, 496.0))
	spawn_pickup("medical_materials", 2 if stage_number == 1 else 1, Vector2(origin + WORKBENCH_OFFSET - 100.0, 496.0))
	if stage_number == 1 or stage_number % 3 == 0:
		spawn_pickup("wiring", 1, Vector2(origin + WORKBENCH_OFFSET + 80.0, 496.0))
	if stage_type in ["alien_base", "major_ship", "mothership", "fleet_jump", "asteroid"]:
		spawn_pickup("alien_tech", 1, Vector2(origin + TERMINAL_OFFSET - 65.0, 496.0))
	if stage_number % 4 == 0:
		spawn_pickup("power_cell", 1, Vector2(origin + TERMINAL_OFFSET + 45.0, 496.0))
	if stage_number == 1:
		spawn_pickup("medkit", 1, Vector2(origin + TERMINAL_OFFSET - 155.0, 496.0))

func _spawn_boss_for_stage() -> void:
	var boss_name: String = str(current_stage.get("boss", "SECTOR BOSS"))
	var boss_style: String = "armoured"
	var stage_type: String = str(current_stage.get("type", "city"))
	if stage_type in ["road", "flying", "flight_out", "airbase", "fleet_jump"]:
		boss_style = "machine"
	elif stage_type in ["jungle", "asteroid"]:
		boss_style = "organic"
	if stage_number == 20 and campaign_id == "earth":
		boss_name = "LOOM ACCESS GUARDIAN"
		boss_sequence_start(boss_name, section_origin + 9200.0, 300, "machine")
	elif stage_number == 20 and campaign_id == "space":
		boss_name = "FIRST CANTOR VAELOR"
		boss_sequence_start(boss_name, section_origin + 9200.0, 520, "machine")
	else:
		boss_sequence_start(boss_name, section_origin + 9200.0, 230 + mini(stage_number, 5) * 8, boss_style)

func boss_sequence_start(boss_name: String, x: float, max_hp: int, style: String) -> void:
	boss = BOSS_SCENE.instantiate() as SectorBoss
	boss.boss_name = boss_name
	boss.max_health = max_hp
	boss.boss_style = style
	boss.global_position = Vector2(x, FLOOR_Y)
	boss.patrol_range = 75.0 + float(stage_number % 4) * 10.0
	boss.move_speed = 17.0 + float(mini(stage_number, 10))
	boss.ranged_damage = 8 + int(stage_number / 4)
	boss.defeated.connect(_on_boss_defeated)
	add_child(boss)

func _spawn_stage_companions(origin: float) -> void:
	for old_npc in companion_nodes:
		if is_instance_valid(old_npc):
			old_npc.queue_free()
	companion_nodes.clear()
	var crew: Array[String] = []
	if stage_number == 20:
		# The final refuge and boss convergence show all Eight in one shared story space.
		crew.append_array(EARTH_CREW)
		for space_character in SPACE_CREW:
			if not crew.has(space_character):
				crew.append(space_character)
	else:
		crew.append_array(EARTH_CREW if campaign_id == "earth" else SPACE_CREW)
	var index: int = 0
	for character_id in crew:
		if character_id == player_character_id:
			continue
		var npc := NPC_SCENE.instantiate() as WorldNpc
		npc.npc_id = character_id
		npc.display_name = str(CHARACTER_NAMES.get(character_id, character_id.to_upper()))
		var companion_spacing: float = 48.0 if stage_number == 20 else 74.0
		var companion_base: float = COMPANION_OFFSET
		npc.global_position = Vector2(origin + companion_base + float(index) * companion_spacing, FLOOR_Y)
		npc.visible = false
		add_child(npc)
		companion_nodes.append(npc)
		index += 1

func spawn_pickup(kind: String, amount: int, at: Vector2) -> void:
	var pickup := PICKUP_SCENE.instantiate() as WorldPickup
	pickup.pickup_type = kind
	pickup.amount = amount
	pickup.global_position = at
	add_child(pickup)

func _on_enemy_defeated(at: Vector2) -> void:
	enemy_defeat_count += 1
	# These are invader enemies. Their drops never refill the human rifle pool.
	if enemy_defeat_count % 2 == 0:
		spawn_pickup("alien_ammo", 3 + (enemy_defeat_count % 3), at + Vector2(0.0, -12.0))
	else:
		spawn_pickup("scrap", 1, at + Vector2(0.0, -10.0))
	if enemy_defeat_count % 4 == 0:
		spawn_pickup("alien_gun", 8, at + Vector2(26.0, -8.0))
	if stage_number >= 9 and enemy_defeat_count % 5 == 0:
		spawn_pickup("alien_tech", 1, at + Vector2(-24.0, -8.0))

func _on_boss_defeated(at: Vector2) -> void:
	boss_defeated = true
	_set_gate_open(_stage_gate_id("combat"), true)
	# Once the boss falls, ordinary hostiles left behind withdraw or are neutralised so the
	# safe pocket is genuinely safe and cannot be farmed by looping combat.
	for hostile in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(hostile) and hostile != boss and hostile.has_method("take_damage"):
			hostile.queue_free()
	for shot in get_tree().get_nodes_in_group("projectiles"):
		if is_instance_valid(shot) and str(shot.get("faction")) == "enemy":
			shot.queue_free()
	spawn_pickup("scrap", 4, at + Vector2(26.0, -8.0))
	spawn_pickup("alien_tech", 1, at + Vector2(50.0, -8.0))
	spawn_pickup("alien_ammo", 8, at + Vector2(72.0, -8.0))
	if player != null:
		player._show_status("%s defeated - keep moving; the camera stays in the same world" % str(current_stage.get("boss", "Boss")))
	objective_label.text = "OBJECTIVE: run through the opened route into the next safe pocket; the rear entrance will seal"
	_refresh_phase_ui()

func _process(delta: float) -> void:
	if intro_active:
		intro_anim_time += delta
		queue_redraw()
		return
	_process_ambient_radio(delta)
	world_anim_time += delta
	if player != null and is_instance_valid(player):
		queue_redraw()
	if stage_card_timer > 0.0:
		stage_card_timer = maxf(0.0, stage_card_timer - delta)
		if is_instance_valid(stage_card_layer):
			var card_alpha: float = 1.0 if stage_card_timer > 0.42 else clampf(stage_card_timer / 0.42, 0.0, 1.0)
			# CanvasLayer is not a CanvasItem; fade its visual children instead.
			for card_child in stage_card_layer.get_children():
				if card_child is CanvasItem:
					var card_item: CanvasItem = card_child as CanvasItem
					var card_modulate: Color = card_item.modulate
					card_modulate.a = card_alpha
					card_item.modulate = card_modulate
		if stage_card_timer <= 0.0 and is_instance_valid(stage_card_layer):
			stage_card_layer.queue_free()
			stage_card_layer = null
			stage_card_panel = null
	if player == null or not is_instance_valid(player):
		return
	if player.mounted_mode:
		_update_mounted_travel(delta)
	if current_phase == "COMBAT" and not boss_defeated:
		_process_enemy_waves()
	if current_phase == "COMBAT" and boss_defeated and player.global_position.x >= section_origin + SAFE_ENTRY_OFFSET:
		_enter_safe_pocket()
	elif current_phase == "SAFE_POCKET" and next_exit_unlocked and player.global_position.x >= section_origin + SECTION_TRANSITION_OFFSET:
		_advance_stage()
	_update_hud_values()

func _process_enemy_waves() -> void:
	while stage_wave_index < WAVE_TRIGGER_OFFSETS.size() and player.global_position.x >= section_origin + WAVE_TRIGGER_OFFSETS[stage_wave_index]:
		var trigger_offset: float = WAVE_TRIGGER_OFFSETS[stage_wave_index]
		var spawn_x: float = maxf(section_origin + trigger_offset + 180.0, player.global_position.x + 140.0)
		var stage_type: String = str(current_stage.get("type", "city"))
		var wave_key: String = "%s_wave_%02d_%02d" % [campaign_id, stage_number, stage_wave_index + 1]
		# Each squad has 2 or 3 enemies. The bulkhead is wide/tall enough to stop a sprint past the encounter.
		_create_gate(wave_key, section_origin + trigger_offset + 560.0, false, Color("#d6a95b"), 260.0)
		var squad_size: int = 3 if stage_wave_index % 2 == 1 else 2
		wave_gate_remaining[wave_key] = squad_size
		for squad_index in range(squad_size):
			var enemy := _spawn_enemy_at(spawn_x + float(squad_index) * 135.0, stage_type, stage_wave_index + squad_index + 2)
			enemy.defeated.connect(_on_wave_enemy_defeated.bind(wave_key))
		stage_wave_index += 1
		if player != null:
			player._show_status("HOSTILES AHEAD — clear this squad to release the bulkhead. Their dodge tells are readable; vary shots and melee range.")

func _on_wave_enemy_defeated(_at: Vector2, wave_key: String) -> void:
	if not wave_gate_remaining.has(wave_key):
		return
	wave_gate_remaining[wave_key] = int(wave_gate_remaining[wave_key]) - 1
	if int(wave_gate_remaining[wave_key]) <= 0:
		wave_gate_remaining.erase(wave_key)
		_set_gate_open(wave_key, true)
		if player != null:
			player._show_status("Squad cleared. Bulkhead unlocked — keep advancing.")

func _update_mounted_travel(delta: float) -> void:
	var stage_type: String = str(current_stage.get("type", "road"))
	var speed: float = 105.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		speed = 175.0
	elif Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		speed = 42.0
	if stage_type in ["flying", "flight_out"]:
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			vehicle_lane -= 165.0 * delta
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			vehicle_lane += 165.0 * delta
		vehicle_lane = clampf(vehicle_lane, 270.0, 525.0)
	else:
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			vehicle_lane -= 90.0 * delta
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			vehicle_lane += 90.0 * delta
		vehicle_lane = clampf(vehicle_lane, FLOOR_Y - 60.0, FLOOR_Y)
	# Vehicle/flight movement is advanced manually, so explicitly respect squad bulkheads.
	if current_phase == "COMBAT" and not boss_defeated:
		for gate_id in gate_nodes.keys():
			if not str(gate_id).contains("_wave_"):
				continue
			var gate_data: Dictionary = gate_nodes[gate_id]
			var gate_visual: Polygon2D = gate_data.get("visual") as Polygon2D
			var gate_x: float = float(gate_data.get("x", 0.0))
			if is_instance_valid(gate_visual) and gate_visual.visible and gate_x > player.global_position.x and gate_x - player.global_position.x < 220.0:
				speed = 0.0
				break
	if is_instance_valid(boss) and not boss_defeated and boss.global_position.x - player.global_position.x < 185.0:
		speed = 0.0
	if boss_defeated:
		speed = 205.0
	player.global_position.x += speed * delta
	player.global_position.y = vehicle_lane
	player.facing = 1

func _enter_safe_pocket() -> void:
	_clear_ambient_radio()
	current_phase = "SAFE_POCKET"
	_set_gate_open(_stage_gate_id("combat"), false)
	if player.mounted_mode:
		player.set_mounted_mode(false)
		player.global_position.y = FLOOR_Y
	player.set_checkpoint(Vector2(section_origin + SAFE_ENTRY_OFFSET + 30.0, FLOOR_Y))
	for npc in companion_nodes:
		if is_instance_valid(npc):
			npc.visible = true
	player._show_status("Safe pocket secured. Rear entrance sealed. Search finite supplies, craft and talk before opening the next route.")
	_refresh_phase_ui()
	queue_redraw()

func _advance_stage() -> void:
	_set_gate_open(_stage_gate_id("pocket"), false)
	if campaign_id == "space" and stage_number == 20:
		# The final route ends after the Space team's Loom encounter. Normally the epilogue
		# is triggered from the archive console before the player reaches this branch.
		_show_final_card()
		return
	var previous_campaign: String = campaign_id
	var previous_stage: int = stage_number
	if previous_campaign == "earth":
		if previous_stage < 20:
			earth_stage_number = previous_stage + 1
		campaign_id = "space"
		stage_number = space_stage_number
	else:
		if previous_stage < 20:
			space_stage_number = previous_stage + 1
		campaign_id = "earth"
		stage_number = earth_stage_number
	global_stage_index += 1
	# No fade or reload: the next crew's stage is built ahead in the same scrolling world.
	_build_stage(stage_number, false)
	var guest_note: String = " (guest turn)" if active_control_is_guest else ""
	player._show_status("PASS THE CONTROLS TO PLAYER %d. %s %02d: %s%s. The other three crew members are AI." % [active_player_number, campaign_id.to_upper(), stage_number, str(current_stage.get("title", "Next Stage")), guest_note])
	_refresh_phase_ui()
	# Pass-and-play hand-off pauses combat without hiding the world or loading a separate screen.
	if human_player_count > 1:
		var controlled_name: String = str(CHARACTER_NAMES.get(player_character_id, player_character_id.to_upper()))
		_show_pass_handoff("PASS TO PLAYER %d%s" % [active_player_number, " (GUEST CREW TURN)" if active_control_is_guest else ""], "%s controls %s | %s stage %02d: %s" % ["PLAYER %d" % active_player_number, controlled_name, campaign_id.to_upper(), stage_number, str(current_stage.get("title", "Next Stage"))])

func _show_pass_handoff(title_text: String, detail_text: String) -> void:
	if human_player_count <= 1:
		return
	if is_instance_valid(pass_handoff_layer):
		pass_handoff_layer.queue_free()
	pass_handoff_active = true
	pass_handoff_layer = CanvasLayer.new()
	pass_handoff_layer.name = "PassAndPlayHandoff"
	pass_handoff_layer.layer = 30
	pass_handoff_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pass_handoff_layer)
	var panel := ColorRect.new()
	panel.position = Vector2(330, 245)
	panel.size = Vector2(620, 210)
	panel.color = Color(0.025, 0.045, 0.065, 0.97)
	pass_handoff_layer.add_child(panel)
	var border := ColorRect.new()
	border.position = Vector2(330, 245)
	border.size = Vector2(620, 3)
	border.color = Color("#83e8dc")
	pass_handoff_layer.add_child(border)
	_make_label(pass_handoff_layer, "PASS-AND-PLAY", Vector2(360, 265), Vector2(560, 25), 14, Color("#83e8dc"))
	_make_label(pass_handoff_layer, title_text, Vector2(360, 295), Vector2(560, 42), 25, Color("#f1cf80"))
	_make_label(pass_handoff_layer, detail_text, Vector2(360, 340), Vector2(560, 30), 15, Color("#e7edf4"))
	_make_label(pass_handoff_layer, "The world remains visible. Hand the controls to the next player, then continue.", Vector2(360, 370), Vector2(560, 28), 12, Color("#9db4c5"))
	var continue_button := Button.new()
	continue_button.text = "READY — CONTINUE [ENTER]"
	continue_button.position = Vector2(360, 405)
	continue_button.size = Vector2(560, 34)
	continue_button.add_theme_font_size_override("font_size", 14)
	continue_button.pressed.connect(_dismiss_pass_handoff)
	pass_handoff_layer.add_child(continue_button)
	continue_button.grab_focus()
	get_tree().paused = true

func _dismiss_pass_handoff() -> void:
	if not pass_handoff_active:
		return
	pass_handoff_active = false
	get_tree().paused = false
	if is_instance_valid(pass_handoff_layer):
		pass_handoff_layer.queue_free()
	pass_handoff_layer = null
	if is_instance_valid(player):
		player.jump_pressed = false
		player.reload_pressed = false
		player.melee_pressed = false
		player.interact_pressed = false
		player.medkit_pressed = false
		player.device_pressed = false
		player.weapon_switch_pressed = false
		player.visual_preview_pressed = false
		player._show_status("Ready. Other crew members are controlled by squad AI.")

func _on_player_interact() -> void:
	if dialogue_active:
		_advance_dialogue()
		return
	if workbench_panel != null and workbench_panel.visible:
		workbench_panel.visible = false
		return
	if current_phase == "SAFE_POCKET":
		var near_npc: bool = false
		for npc in companion_nodes:
			if is_instance_valid(npc) and npc.visible and absf(player.global_position.x - npc.global_position.x) < 95.0:
				near_npc = true
				break
		if near_npc and not refuge_dialogue_seen:
			var stage_dialogue: Dictionary = _dialogue_for_stage(stage_number)
			var lines: Array = stage_dialogue.get("refuge_dialogue", [])
			if lines.is_empty():
				lines = [{"speaker": "CREW RADIO", "text": "Count the supplies, check the route, and tell the others what you found."}]
			_start_dialogue(lines, "refuge")
			return
		if absf(player.global_position.x - (section_origin + WORKBENCH_OFFSET)) < 100.0:
			_open_workbench()
			return
		if absf(player.global_position.x - (section_origin + TERMINAL_OFFSET)) < 105.0:
			if campaign_id == "space" and stage_number == 20 and boss_defeated:
				_start_dialogue(ending_dialogue_lines, "ending")
			else:
				var note: String = str(current_stage.get("objective", "Inspect the route records."))
				_start_dialogue([{"speaker": "A E G I S ARCHIVE", "text": note}], "lore")
			return
		if absf(player.global_position.x - (section_origin + EXIT_CONSOLE_OFFSET)) < 110.0:
			if campaign_id == "space" and stage_number == 20:
				player._show_status("The campaign's final records are at the archive console. Press E near the terminal to view the ending.")
			else:
				next_exit_unlocked = true
				_set_gate_open(_stage_gate_id("pocket"), true)
				var next_crew: String = "space" if campaign_id == "earth" else "earth"
				var next_number: int = space_stage_number if next_crew == "space" else earth_stage_number
				var next_title: String = str((routes.get(next_crew, [])[next_number - 1] as Dictionary).get("title", "Unknown"))
				player._show_status("Forward entrance open. Next: %s %02d — %s. The previous refuge seals behind you." % [next_crew.to_upper(), next_number, next_title])
				objective_label.text = "OBJECTIVE: enter %s %02d - %s" % [next_crew.to_upper(), next_number, next_title]
			return
		player._show_status("Explore the safe pocket: collect finite supplies, speak to the crew, use the workbench and open the forward entrance.")
	else:
		player._show_status("Objective: %s. Defeat %s to open the forward route." % [str(current_stage.get("objective", "Advance")), str(current_stage.get("boss", "the boss"))])

func _dialogue_for_stage(stage_id: int) -> Dictionary:
	var campaign_dialogue: Array = dialogue_data.get(campaign_id, [])
	if stage_id > 0 and stage_id <= campaign_dialogue.size():
		return campaign_dialogue[stage_id - 1] as Dictionary
	return {}

func _start_ambient_radio(lines: Array) -> void:
	ambient_radio_lines.clear()
	for line in lines:
		if line is Dictionary:
			ambient_radio_lines.append(line as Dictionary)
	ambient_radio_index = 0
	ambient_radio_timer = 0.0
	_show_ambient_radio_line()

func _show_ambient_radio_line() -> void:
	if ambient_radio_index < 0 or ambient_radio_index >= ambient_radio_lines.size():
		_clear_ambient_radio()
		return
	var line: Dictionary = ambient_radio_lines[ambient_radio_index]
	var speaker: String = str(line.get("speaker", "RADIO"))
	var spoken_text: String = str(line.get("text", ""))
	radio_label.text = "%s: %s" % [speaker, spoken_text]
	radio_panel.visible = true
	ambient_radio_timer = clampf(float(spoken_text.length()) / 18.0, 2.4, 5.5)

func _process_ambient_radio(delta: float) -> void:
	if ambient_radio_lines.is_empty() or dialogue_active or intro_active:
		return
	ambient_radio_timer -= delta
	if ambient_radio_timer <= 0.0:
		ambient_radio_index += 1
		if ambient_radio_index >= ambient_radio_lines.size():
			_clear_ambient_radio()
		else:
			_show_ambient_radio_line()

func _clear_ambient_radio() -> void:
	ambient_radio_lines.clear()
	ambient_radio_index = 0
	ambient_radio_timer = 0.0
	if is_instance_valid(radio_panel):
		radio_panel.visible = false

func _start_dialogue(lines: Array, kind: String) -> void:
	if kind != "action":
		_clear_ambient_radio()
	dialogue_lines.clear()
	for line in lines:
		if line is Dictionary:
			dialogue_lines.append(line as Dictionary)
	if dialogue_lines.is_empty():
		return
	dialogue_kind = kind
	dialogue_index = 0
	dialogue_active = true
	dialogue_panel.visible = true
	_display_dialogue_line()

func _advance_dialogue() -> void:
	dialogue_index += 1
	if dialogue_index >= dialogue_lines.size():
		var completed_kind: String = dialogue_kind
		_close_dialogue()
		if completed_kind == "refuge":
			refuge_dialogue_seen = true
			player._show_status("Crew conversation recorded in the journal.")
		elif completed_kind == "ending":
			_start_dialogue(family_epilogue_lines, "family")
		elif completed_kind == "family":
			_close_dialogue()
			_show_final_card()
		elif completed_kind == "action":
			player._show_status("Mission radio chatter recorded. You can continue fighting and exploring.")
		return
	_display_dialogue_line()

func _display_dialogue_line() -> void:
	if dialogue_lines.is_empty() or dialogue_index < 0 or dialogue_index >= dialogue_lines.size():
		return
	var line: Dictionary = dialogue_lines[dialogue_index]
	dialogue_speaker.text = str(line.get("speaker", "THE EIGHT"))
	dialogue_text.text = str(line.get("text", "")) + "\n\n[E] Continue    [Esc] Skip dialogue"
	dialogue_panel.visible = true

func _close_dialogue() -> void:
	dialogue_active = false
	dialogue_kind = ""
	dialogue_lines.clear()
	dialogue_index = 0
	if is_instance_valid(dialogue_panel):
		dialogue_panel.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key_event: InputEventKey = event as InputEventKey
	if intro_active:
		if key_event.keycode in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_advance_intro()
		elif key_event.keycode == KEY_ESCAPE:
			if key_event.shift_pressed:
				_finish_intro()
			else:
				_skip_intro_scene()
		return
	if key_event.keycode == KEY_ESCAPE:
		if workbench_panel != null and workbench_panel.visible:
			workbench_panel.visible = false
		elif dialogue_active:
			_close_dialogue()
		elif radio_panel != null and radio_panel.visible:
			_clear_ambient_radio()

func _open_workbench() -> void:
	if player == null:
		return
	workbench_panel.visible = true
	_update_workbench_text()
	player._show_status("Workbench: recipe costs are shown before crafting. Human and alien ammunition never substitute for each other.")

func _update_workbench_text() -> void:
	if workbench_inventory_label == null or player == null:
		return
	workbench_inventory_label.text = "INVENTORY\nScrap: %d   Ammo components: %d\nMedical materials: %d   Wiring: %d\nPower cells: %d   Alien tech: %d\nMedkits: %d   Disruptors: %d\nVehicle/aircraft integrity: %d/100" % [player.scrap, player.ammo_components, player.medical_materials, player.wiring, player.power_cells, player.alien_tech, player.medkits, player.field_devices, player.vehicle_health]

func _craft_from_ui(recipe: String) -> void:
	if player == null:
		return
	player.craft_item(recipe)
	_update_workbench_text()

func _make_label(parent: Node, text_value: String, pos: Vector2, box_size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.position = pos
	label.size = box_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label

func _create_hud() -> void:
	hud = CanvasLayer.new()
	hud.name = "HUD"
	add_child(hud)
	var top_panel := ColorRect.new()
	top_panel.color = Color(0.015, 0.025, 0.045, 0.94)
	top_panel.position = Vector2(0, 0)
	top_panel.size = Vector2(1280, 106)
	hud.add_child(top_panel)
	_make_label(hud, "THE EIGHT  //  FRACTURE OF TOMORROW", Vector2(16, 3), Vector2(500, 22), 16, Color("#83e8dc"))
	phase_label = _make_label(hud, "", Vector2(520, 3), Vector2(744, 22), 14, Color("#f1cf80"))
	phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_label = _make_label(hud, "", Vector2(16, 26), Vector2(1245, 20), 13, Color("#edf2f4"))
	resources_label = _make_label(hud, "", Vector2(16, 45), Vector2(1245, 18), 11, Color("#9fd4cf"))
	objective_label = _make_label(hud, "", Vector2(16, 63), Vector2(1245, 18), 12, Color("#c2d0dc"))
	help_label = _make_label(hud, "", Vector2(16, 82), Vector2(1245, 15), 10, Color("#91a4b7"))
	stage_progress_bar = ProgressBar.new()
	stage_progress_bar.name = "StageProgress"
	stage_progress_bar.position = Vector2(16, 101)
	stage_progress_bar.size = Vector2(1248, 4)
	stage_progress_bar.min_value = 0.0
	stage_progress_bar.max_value = SECTION_WIDTH
	stage_progress_bar.value = 0.0
	stage_progress_bar.show_percentage = false
	stage_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var progress_track := StyleBoxFlat.new()
	progress_track.bg_color = Color("#192a38")
	var progress_fill := StyleBoxFlat.new()
	progress_fill.bg_color = Color("#83e8dc")
	stage_progress_bar.add_theme_stylebox_override("background", progress_track)
	stage_progress_bar.add_theme_stylebox_override("fill", progress_fill)
	hud.add_child(stage_progress_bar)
	status_label = _make_label(hud, "", Vector2(16, 126), Vector2(880, 25), 14, Color("#ffe19a"))
	radio_panel = ColorRect.new()
	radio_panel.name = "AmbientRadioBark"
	radio_panel.position = Vector2(16, 486)
	radio_panel.size = Vector2(940, 46)
	radio_panel.color = Color(0.015, 0.025, 0.045, 0.84)
	radio_panel.visible = false
	hud.add_child(radio_panel)
	radio_label = _make_label(radio_panel, "", Vector2(12, 4), Vector2(916, 38), 13, Color("#e7edf4"))
	boss_label = _make_label(hud, "", Vector2(900, 126), Vector2(360, 25), 15, Color("#ff8378"))
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	interaction_prompt = _make_label(hud, "", Vector2(825, 154), Vector2(430, 24), 13, Color("#f1cf80"))
	vehicle_health_label = _make_label(hud, "", Vector2(900, 180), Vector2(350, 22), 13, Color("#8de8e2"))

	dialogue_panel = ColorRect.new()
	dialogue_panel.color = Color(0.015, 0.025, 0.045, 0.96)
	dialogue_panel.position = Vector2(16, 542)
	dialogue_panel.size = Vector2(880, 162)
	dialogue_panel.visible = false
	hud.add_child(dialogue_panel)
	dialogue_speaker = _make_label(dialogue_panel, "", Vector2(14, 7), Vector2(840, 24), 16, Color("#83e8dc"))
	dialogue_text = _make_label(dialogue_panel, "", Vector2(14, 34), Vector2(845, 120), 15, Color("#edf2f4"))

	workbench_panel = ColorRect.new()
	workbench_panel.color = Color(0.02, 0.04, 0.06, 0.98)
	workbench_panel.position = Vector2(900, 394)
	workbench_panel.size = Vector2(364, 312)
	workbench_panel.visible = false
	hud.add_child(workbench_panel)
	_make_label(workbench_panel, "FIELD WORKBENCH", Vector2(12, 8), Vector2(340, 24), 17, Color("#83e8dc"))
	workbench_inventory_label = _make_label(workbench_panel, "", Vector2(12, 36), Vector2(340, 100), 12, Color("#dbe5ec"))
	var craft_ammo_button := Button.new()
	craft_ammo_button.text = "Craft 12 rifle rounds  |  2 scrap + 1 ammo component"
	craft_ammo_button.position = Vector2(12, 140)
	craft_ammo_button.size = Vector2(340, 32)
	craft_ammo_button.add_theme_font_size_override("font_size", 11)
	craft_ammo_button.pressed.connect(_craft_from_ui.bind("rifle_ammo"))
	workbench_panel.add_child(craft_ammo_button)
	var craft_med_button := Button.new()
	craft_med_button.text = "Craft medkit  |  2 medical + 1 scrap"
	craft_med_button.position = Vector2(12, 178)
	craft_med_button.size = Vector2(340, 32)
	craft_med_button.add_theme_font_size_override("font_size", 12)
	craft_med_button.pressed.connect(_craft_from_ui.bind("medkit"))
	workbench_panel.add_child(craft_med_button)
	var repair_button := Button.new()
	repair_button.text = "Repair vehicle/aircraft  |  2 scrap + 1 wiring"
	repair_button.position = Vector2(12, 216)
	repair_button.size = Vector2(340, 32)
	repair_button.add_theme_font_size_override("font_size", 11)
	repair_button.pressed.connect(_craft_from_ui.bind("repair"))
	workbench_panel.add_child(repair_button)
	var device_button := Button.new()
	device_button.text = "Craft disruptor  |  1 cell + 2 wiring + 1 alien tech"
	device_button.position = Vector2(12, 254)
	device_button.size = Vector2(340, 32)
	device_button.add_theme_font_size_override("font_size", 10)
	device_button.pressed.connect(_craft_from_ui.bind("field_device"))
	workbench_panel.add_child(device_button)

func _show_stage_title_card() -> void:
	if is_instance_valid(stage_card_layer):
		stage_card_layer.queue_free()
	stage_card_layer = CanvasLayer.new()
	stage_card_layer.name = "StageEntryCard"
	stage_card_layer.layer = 18
	add_child(stage_card_layer)
	stage_card_timer = 2.8
	var panel := ColorRect.new()
	panel.position = Vector2(24, 136)
	panel.size = Vector2(545, 82)
	panel.color = Color(0.012, 0.025, 0.043, 0.92)
	stage_card_layer.add_child(panel)
	stage_card_panel = panel
	var edge := ColorRect.new()
	edge.position = Vector2(24, 136)
	edge.size = Vector2(545, 3)
	edge.color = Color("#80d8d9") if campaign_id == "earth" else Color("#bd8cf0")
	stage_card_layer.add_child(edge)
	_make_label(stage_card_layer, "%s  //  STAGE %02d" % [campaign_id.to_upper(), stage_number], Vector2(42, 145), Vector2(500, 20), 12, Color("#80d8d9") if campaign_id == "earth" else Color("#bd8cf0"))
	_make_label(stage_card_layer, str(current_stage.get("title", "Unknown")), Vector2(42, 165), Vector2(500, 28), 21, Color("#f2f4f7"))
	_make_label(stage_card_layer, str(current_stage.get("zone", "")), Vector2(42, 192), Vector2(500, 19), 10, Color("#b7c9d4"))

func _refresh_phase_ui() -> void:
	if phase_label == null:
		return
	var title: String = str(current_stage.get("title", "Campaign"))
	var crew_text: String = "EARTH CREW" if campaign_id == "earth" else "SPACE CREW"
	if current_phase == "COMBAT":
		phase_label.text = "GLOBAL %02d/40  |  %s %02d/20  |  P%d%s  |  %s" % [global_stage_index, crew_text, stage_number, active_player_number, " GUEST" if active_control_is_guest else "", title.to_upper()]
		objective_label.text = "OBJECTIVE: %s" % str(current_stage.get("objective", "Defeat the boss and advance."))
		help_label.text = "A/D: move   Shift: run   Space/W/Up: jump or double-jump   Mouse: aim any lane   I/W+J: aim up   K/S+J: aim down/crouch-fire   F: melee   R: reload   T: alien gun   Q: medkit   V: disruptor   E: interact"
	elif current_phase == "SAFE_POCKET":
		phase_label.text = "GLOBAL %02d/40  |  %s %02d/20  |  SAFE POCKET: %s" % [global_stage_index, crew_text, stage_number, title.to_upper()]
		if campaign_id == "space" and stage_number == 20:
			objective_label.text = "OBJECTIVE: review the changed timeline at the archive terminal and make the next decision"
		else:
			objective_label.text = "OBJECTIVE: finite salvage, crew conversation and crafting; open the next crew's forward entrance when ready"
		help_label.text = "E: interact / talk / workbench / entrance   Mouse/J: fire   F: melee   R: reload   Q: medkit   V: disruptor   Pass-and-play: hand off after each stage"

func _update_hud_values() -> void:
	if player == null or stats_label == null:
		return
	if stage_progress_bar != null:
		stage_progress_bar.max_value = SECTION_WIDTH
		stage_progress_bar.value = clampf(player.global_position.x - section_origin, 0.0, SECTION_WIDTH)
	var weapon_line: String = "RIFLE %d/%d +%d" % [player.ammo_in_mag, 12, player.reserve_ammo]
	if player.current_weapon == "alien":
		weapon_line = "ALIEN %d/%d +%d" % [player.alien_ammo_in_mag, 8, player.alien_reserve_ammo]
	stats_label.text = "%s   HP %d/%d   %s   MED %d   DEV %d" % [player.character_name, player.health, player.max_health, weapon_line, player.medkits, player.field_devices]
	resources_label.text = "SCRAP %d | AMMO PARTS %d | WIRING %d | MED MATERIALS %d | POWER CELLS %d | ALIEN TECH %d" % [player.scrap, player.ammo_components, player.wiring, player.medical_materials, player.power_cells, player.alien_tech]
	status_label.text = player.status_message
	boss_label.visible = current_phase == "COMBAT" and is_instance_valid(boss) and not boss_defeated
	if boss_label.visible and is_instance_valid(boss):
		boss_label.text = "%s  %d / %d" % [boss.boss_name, boss.health, boss.max_health]
		var boss_hint: String = str(current_stage.get("boss_hint", "Read its attack cue and look for a recovery window."))
		if player.global_position.x >= section_origin + 700.0:
			objective_label.text = "BOSS CUE: %s" % boss_hint
	vehicle_health_label.visible = player.mounted_mode
	if player.mounted_mode:
		vehicle_health_label.text = "%s INTEGRITY  %d / 100" % ["AIRCRAFT" if player.mounted_mode_type == "flight" else "VEHICLE", player.vehicle_health]
	interaction_prompt.text = _interaction_prompt_text()
	if workbench_panel != null and workbench_panel.visible:
		_update_workbench_text()

func _interaction_prompt_text() -> String:
	if current_phase != "SAFE_POCKET" or player == null:
		return ""
	if not refuge_dialogue_seen:
		for npc in companion_nodes:
			if is_instance_valid(npc) and npc.visible and absf(player.global_position.x - npc.global_position.x) < 95.0:
				return "E  TALK TO %s" % npc.display_name
	if absf(player.global_position.x - (section_origin + WORKBENCH_OFFSET)) < 105.0:
		return "E  OPEN FIELD WORKBENCH"
	if absf(player.global_position.x - (section_origin + TERMINAL_OFFSET)) < 105.0:
		return "E  INSPECT MISSION RECORDS / TIMELINE"
	if absf(player.global_position.x - (section_origin + EXIT_CONSOLE_OFFSET)) < 115.0:
		return "E  %s" % ("VIEW FINAL TIMELINE" if campaign_id == "space" and stage_number == 20 else "OPEN NEXT CREW STAGE")
	return ""

func _get_stage_title(index: int) -> String:
	var campaign_stages: Array = routes.get(campaign_id, [])
	if index >= 1 and index <= campaign_stages.size():
		return str((campaign_stages[index - 1] as Dictionary).get("title", "Unknown"))
	return "Unknown"

func _show_final_card() -> void:
	if final_card_layer != null:
		final_card_layer.queue_free()
	final_card_layer = CanvasLayer.new()
	add_child(final_card_layer)
	var overlay := ColorRect.new()
	overlay.color = Color(0.01, 0.015, 0.03, 0.97)
	overlay.size = Vector2(1280, 720)
	final_card_layer.add_child(overlay)
	_make_label(final_card_layer, "HISTORY HAS CHANGED.", Vector2(190, 180), Vector2(900, 62), 38, Color("#83e8dc"))
	_make_label(final_card_layer, "THE WAR IS NOT OVER.", Vector2(190, 245), Vector2(900, 62), 34, Color("#f1cf80"))
	_make_label(final_card_layer, "He has lost the past he knew. He has not lost the chance to love.", Vector2(190, 335), Vector2(900, 65), 21, Color("#e7edf4"))
	_make_label(final_card_layer, "Part I complete - the next fractures must be solved one world at a time.", Vector2(190, 410), Vector2(900, 40), 16, Color("#9db4c5"))
	var return_button := Button.new()
	return_button.text = "RETURN TO CAMPAIGN SELECT"
	return_button.position = Vector2(190, 500)
	return_button.size = Vector2(430, 52)
	return_button.pressed.connect(_return_to_menu)
	final_card_layer.add_child(return_button)
	ending_finished = true

func _return_to_menu() -> void:
	get_tree().reload_current_scene()

func _draw() -> void:
	if intro_active:
		_draw_intro_background()
		return
	draw_rect(Rect2(-1000, -1000, WORLD_RIGHT_LIMIT + 2000.0, 3000.0), Color("#0d1725"), true)
	# Stage geometry remains in one world, but only nearby environment art is redrawn.
	# This prevents performance from degrading as earlier stages remain behind the player.
	var focus_x: float = player.global_position.x if player != null and is_instance_valid(player) else 0.0
	var visible_left: float = focus_x - 1700.0
	var visible_right: float = focus_x + 2200.0
	for section in generated_sections:
		var origin: float = float(section.get("origin", 0.0))
		if origin + SECTION_WIDTH < visible_left or origin > visible_right:
			continue
		var typ: String = str(section.get("type", "city"))
		var stage_id: int = int(section.get("stage", 1))
		var base_color: Color = Color("#15273a")
		match typ:
			"city":
				base_color = Color("#18283a")
			"road":
				base_color = Color("#202c39")
			"jungle":
				base_color = Color("#142b27")
			"alien_base":
				base_color = Color("#1b2335")
			"airbase":
				base_color = Color("#1c2c3b")
			"flying", "flight_out":
				base_color = Color("#10253d")
			"asteroid", "fleet_jump":
				base_color = Color("#101a2d")
			"major_ship", "mothership":
				base_color = Color("#131f31")
		draw_rect(Rect2(origin - 50.0, 0.0, SECTION_WIDTH + 100.0, FLOOR_Y), base_color, true)
		_draw_stage_backdrop(origin, typ, stage_id, focus_x, visible_left, visible_right)
		match typ:
			"city":
				for i in range(int(ceil(SECTION_WIDTH / 355.0))):
					var bx: float = origin + float(i) * 355.0 + float((i * 13 + stage_id * 7) % 35)
					var by: float = 205.0 + float((i * 29 + stage_id * 5) % 95)
					var bw: float = 105.0 + float((i * 7) % 55)
					draw_rect(Rect2(bx, by, bw, FLOOR_Y - by), Color("#203448"), true)
					for wx in range(int(bx + 12.0), int(bx + bw - 10.0), 32):
						for wy in range(int(by + 18.0), 480, 48):
							if (wx + wy + stage_id) % 3 != 0:
								draw_rect(Rect2(float(wx), float(wy), 7.0, 9.0), Color("#b17e55" if (wx + wy) % 2 == 0 else "#3c5a6d"), true)
			"road":
				draw_rect(Rect2(origin - 10.0, 260.0, SECTION_WIDTH + 25.0, 210.0), Color("#252e37"), true)
				draw_rect(Rect2(origin - 10.0, 364.0, SECTION_WIDTH + 25.0, 4.0), Color("#b7b5a3"), true)
				for lane_x in range(int(origin + 40.0), int(origin + SECTION_WIDTH), 125):
					draw_rect(Rect2(float(lane_x), 425.0, 64.0, 5.0), Color("#d8bf72"), true)
				draw_rect(Rect2(origin + 400.0, 284.0, 120.0, 42.0), Color("#514c4c"), true)
				draw_rect(Rect2(origin + 420.0, 270.0, 44.0, 16.0), Color("#8f7469"), true)
			"jungle":
				for i in range(int(ceil(SECTION_WIDTH / 225.0))):
					var tx: float = origin + float(i) * 225.0 + float((i * stage_id) % 24)
					draw_rect(Rect2(tx, 160.0, 20.0, 370.0), Color("#253c31"), true)
					draw_rect(Rect2(tx - 45.0, 145.0 + float(i % 3) * 26.0, 110.0, 95.0), Color("#254a38"), true)
					draw_rect(Rect2(tx - 32.0, 132.0 + float(i % 3) * 26.0, 80.0, 55.0), Color("#315d40"), true)
			"alien_base":
				for i in range(int(ceil(SECTION_WIDTH / 232.0))):
					var px: float = origin + float(i) * 232.0
					draw_rect(Rect2(px, 90.0, 34.0, 440.0), Color("#2a3d50"), true)
					draw_rect(Rect2(px + 8.0, 118.0, 18.0, 16.0), Color("#6dd9d7"), true)
					draw_rect(Rect2(px + 6.0, 225.0, 22.0, 5.0), Color("#804eb0"), true)
			"airbase":
				draw_rect(Rect2(origin + 70.0, 260.0, 300.0, 230.0), Color("#253849"), true)
				draw_rect(Rect2(origin + 120.0, 220.0, 185.0, 42.0), Color("#385266"), true)
				draw_rect(Rect2(origin + 450.0, 235.0, 180.0, 255.0), Color("#243748"), true)
				draw_rect(Rect2(origin + 710.0, 300.0, 230.0, 190.0), Color("#273c4c"), true)
				for rx in range(int(origin + 30.0), int(origin + SECTION_WIDTH), 160):
					draw_rect(Rect2(float(rx), 505.0, 68.0, 5.0), Color("#e6d18d"), true)
			"flying", "flight_out":
				for i in range(int(ceil(SECTION_WIDTH / 285.0))):
					var cx: float = origin + float(i) * 285.0 + float((i * 17 + stage_id) % 60)
					draw_rect(Rect2(cx, 100.0 + float(i % 3) * 65.0, 110.0, 14.0), Color("#263f58"), true)
					draw_rect(Rect2(cx + 18.0, 88.0 + float(i % 3) * 65.0, 52.0, 12.0), Color("#375970"), true)
				draw_rect(Rect2(origin + 680.0, 195.0, 175.0, 48.0), Color("#27394b"), true)
				draw_rect(Rect2(origin + 720.0, 183.0, 60.0, 12.0), Color("#47a8bb"), true)
			"asteroid", "fleet_jump":
				for i in range(16):
					var sx: float = origin + float((i * 139 + stage_id * 41) % int(SECTION_WIDTH))
					var sy: float = 30.0 + float((i * 53 + stage_id * 23) % 280)
					draw_rect(Rect2(sx, sy, 3.0 + float(i % 3), 3.0 + float(i % 3)), Color("#8cb3ce"), true)
				for i in range(int(ceil(SECTION_WIDTH / 410.0))):
					var ax: float = origin + 170.0 + float(i) * 410.0
					draw_rect(Rect2(ax, 270.0 + float(i % 2) * 65.0, 98.0, 65.0), Color("#344153"), true)
					draw_rect(Rect2(ax + 22.0, 250.0 + float(i % 2) * 65.0, 52.0, 20.0), Color("#4f5e70"), true)
			"major_ship", "mothership":
				for i in range(int(ceil(SECTION_WIDTH / 210.0))):
					var hx: float = origin + float(i) * 210.0
					draw_rect(Rect2(hx, 110.0, 14.0, 420.0), Color("#273b50"), true)
					draw_rect(Rect2(hx + 14.0, 155.0, 150.0, 4.0), Color("#38586c"), true)
					draw_rect(Rect2(hx + 32.0, 190.0, 28.0, 6.0), Color("#8050b3"), true)
					for light in range(3):
						draw_rect(Rect2(hx + 34.0 + float(light) * 28.0, 340.0 + float((i + light) % 3) * 25.0, 12.0, 6.0), Color("#55c8cb"), true)
		_draw_stage_foreground_props(origin, typ, stage_id, focus_x, visible_left, visible_right)
		_draw_stage_atmosphere(origin, typ, stage_id, focus_x, visible_left, visible_right)
		# A defeated boss remains as a readable wreck while the breach opens, like the environment tells the story.
		if boss_defeated:
			_draw_boss_wreck(origin, typ)
		# Safe pocket is embedded in the same world instead of being a separate scene.
		draw_rect(Rect2(origin + SAFE_ENTRY_OFFSET, 0.0, SECTION_WIDTH - SAFE_ENTRY_OFFSET, FLOOR_Y), Color(0.035, 0.075, 0.095, 0.63), true)
		for pillar_x in range(int(origin + COMBAT_GATE_OFFSET + 50.0), int(origin + SECTION_WIDTH - 25.0), 150):
			draw_rect(Rect2(float(pillar_x), 80.0, 9.0, FLOOR_Y - 80.0), Color("#273e4b"), true)
			draw_rect(Rect2(float(pillar_x - 5), 80.0, 20.0, 7.0), Color("#52727c"), true)
		draw_string(ThemeDB.fallback_font, Vector2(origin + SAFE_ENTRY_OFFSET + 15.0, 120.0), "SAFE POCKET %02d" % stage_id, HORIZONTAL_ALIGNMENT_LEFT, 220.0, 16, Color("#83e8dc"))
		# Workbench, resource crates and mission terminal are separate from collision geometry.
		draw_rect(Rect2(origin + WORKBENCH_OFFSET - 42.0, FLOOR_Y - 50.0, 84.0, 31.0), Color("#4b5962"), true)
		draw_rect(Rect2(origin + WORKBENCH_OFFSET - 50.0, FLOOR_Y - 58.0, 100.0, 10.0), Color("#8b9ba0"), true)
		draw_rect(Rect2(origin + WORKBENCH_OFFSET - 32.0, FLOOR_Y - 19.0, 8.0, 19.0), Color("#35434e"), true)
		draw_rect(Rect2(origin + WORKBENCH_OFFSET + 23.0, FLOOR_Y - 19.0, 8.0, 19.0), Color("#35434e"), true)
		draw_rect(Rect2(origin + TERMINAL_OFFSET - 20.0, FLOOR_Y - 72.0, 40.0, 70.0), Color("#233a4d"), true)
		draw_rect(Rect2(origin + TERMINAL_OFFSET - 14.0, FLOOR_Y - 63.0, 28.0, 22.0), Color("#63cbd0"), true)
		draw_rect(Rect2(origin + EXIT_CONSOLE_OFFSET - 18.0, FLOOR_Y - 48.0, 36.0, 46.0), Color("#584b31"), true)
		draw_rect(Rect2(origin + EXIT_CONSOLE_OFFSET - 11.0, FLOOR_Y - 39.0, 22.0, 10.0), Color("#e5c477"), true)
	if player != null and is_instance_valid(player) and player.mounted_mode:
		if player.mounted_mode_type == "flight":
			_draw_aircraft(player.global_position)
		else:
			_draw_vehicle(player.global_position)

func _draw_intro_background() -> void:
	# Cinematic framing inspired by classic pixel-art run-and-gun games: environments remain visible,
	# diegetic screens carry mission information, and the same pixel-art language continues into play.
	draw_rect(Rect2(0, 0, 1280, 720), Color("#03060b"), true)
	# Slow pixel-art camera drift keeps the cutscenes alive without using video/3D footage.
	var cinematic_pan := Vector2(sin(intro_anim_time * 0.24 + float(intro_scene_index) * 0.63) * 7.0, sin(intro_anim_time * 0.19) * 2.0)
	draw_set_transform(cinematic_pan, 0.0, Vector2.ONE)
	var base: Color = Color("#101b2b")
	match intro_visual:
		"house": base = Color("#111722")
		"range": base = Color("#172333")
		"medieval": base = Color("#171a26")
		"future_city": base = Color("#0c1831")
		"alien_ship": base = Color("#140f22")
		"lab": base = Color("#122331")
		"server": base = Color("#0c1524")
		"evacuation": base = Color("#1a1824")
		"briefing": base = Color("#0d1a28")
	draw_rect(Rect2(0, 12, 1280, 538), base, true)
	# Strong layered values create depth even when the scene is viewed at native resolution.
	for band in range(7):
		var y: float = float(band) * 66.0 + 24.0
		var a: float = 0.035 + float(band) * 0.009
		draw_rect(Rect2(0, y, 1280, 24), Color(0.26, 0.42, 0.55, a), true)
	# Scene-specific composition.
	match intro_visual:
		"city":
			# Port Meridian at night: city and harbour first, then the Janus distress signal enters the sky.
			draw_rect(Rect2(0, 285, 1280, 164), Color("#0b1c2b"), true)
			draw_rect(Rect2(0, 368, 1280, 84), Color("#102637"), true)
			# Low coastal horizon with pixelated reflections.
			for i in range(34):
				var water_x: float = float((i * 79 + int(intro_anim_time * 18.0)) % 1280)
				var water_y: float = 386.0 + float((i * 23) % 57)
				draw_rect(Rect2(water_x, water_y, 16.0 + float(i % 5) * 5.0, 2.0), Color(0.22, 0.51, 0.62, 0.22 + float(i % 3) * 0.06), true)
			# Apartments, warehouse blocks and harbour offices; irregular heights create a city silhouette.
			for i in range(22):
				var bx: float = float(i) * 59.0 - 14.0
				var bh: float = 90.0 + float((i * 43 + 17) % 150)
				var bw: float = 42.0 + float((i * 11) % 21)
				draw_rect(Rect2(bx, 370.0 - bh, bw, bh), Color("#14283a"), true)
				draw_rect(Rect2(bx, 370.0 - bh, bw, 4.0), Color("#29465a"), true)
				for wy in range(int(384.0 - bh), 357, 18):
					for wx in range(int(bx + 7.0), int(bx + bw - 3.0), 13):
						if (wx * 3 + wy + i) % 5 == 0:
							draw_rect(Rect2(float(wx), float(wy), 4.0, 6.0), Color("#d5a56d") if (wx + wy) % 2 == 0 else Color("#5ba1b4"), true)
			# Port crane and container stacks on the right, readable against the sky.
			draw_rect(Rect2(1030, 143, 13, 230), Color("#243a4a"), true)
			draw_rect(Rect2(890, 143, 310, 11), Color("#344d5c"), true)
			draw_rect(Rect2(1178, 153, 8, 122), Color("#344d5c"), true)
			draw_rect(Rect2(1151, 273, 62, 8), Color("#526a76"), true)
			draw_line(Vector2(895, 154), Vector2(950, 236), Color("#526a76"), 3.0)
			draw_line(Vector2(1180, 154), Vector2(1133, 236), Color("#526a76"), 3.0)
			for i in range(5):
				draw_rect(Rect2(867.0 + float(i) * 78.0, 374, 69, 37), Color("#263e4d" if i % 2 == 0 else "#30404b"), true)
				draw_rect(Rect2(867.0 + float(i) * 78.0, 374, 69, 3), Color("#687780"), true)
			# Two incompatible skyline silhouettes briefly overlap when the temporal signature spikes.
			var skyline_alpha: float = 0.12 + 0.13 * absf(sin(intro_anim_time * 1.7))
			if intro_line_index >= 1:
				for i in range(9):
					var sx: float = 160.0 + float(i) * 116.0
					draw_rect(Rect2(sx, 185.0 + float((i * 37) % 65), 19.0, 195.0), Color(0.78, 0.25, 0.32, skyline_alpha), true)
					draw_rect(Rect2(sx - 13.0, 197.0 + float((i * 37) % 65), 45.0, 5.0), Color(0.88, 0.31, 0.36, skyline_alpha), true)
			# The display is diegetic: a large city emergency board rises into view, not a detached UI card.
			var display_y: float = 107.0 + 5.0 * sin(intro_anim_time * 1.25)
			draw_rect(Rect2(386, display_y, 426, 160), Color("#06111d"), true)
			draw_rect(Rect2(394, display_y + 8.0, 410, 144), Color("#17334c"), true)
			for gx in range(401, 800, 22):
				draw_line(Vector2(float(gx), display_y + 12.0), Vector2(float(gx), display_y + 145.0), Color(0.34, 0.59, 0.73, 0.14), 1.0)
			for gy in range(124, 245, 22):
				draw_line(Vector2(401, float(gy)), Vector2(798, float(gy)), Color(0.34, 0.59, 0.73, 0.14), 1.0)
			if intro_line_index < 2:
				draw_string(ThemeDB.fallback_font, Vector2(547, display_y + 65.0), "SOS", HORIZONTAL_ALIGNMENT_LEFT, 230.0, 40, Color("#a1f4ff"))
			else:
				draw_string(ThemeDB.fallback_font, Vector2(435, display_y + 60.0), "JANUS SIGNAL // LOCK", HORIZONTAL_ALIGNMENT_LEFT, 340.0, 19, Color("#9ce5ee"))
				for i in range(8):
					var bar_h: float = 12.0 + float((i * 17 + int(intro_anim_time * 15.0)) % 43)
					draw_rect(Rect2(430.0 + float(i) * 39.0, display_y + 127.0 - bar_h, 13, bar_h), Color("#e4555a" if i % 3 == 0 else "#58c6cf"), true)
			# A thin, descending red signal appears only after the first radio line.
			if intro_line_index >= 1:
				var pulse: float = 0.65 + 0.3 * absf(sin(intro_anim_time * 4.0))
				draw_line(Vector2(971, 50), Vector2(830, 225), Color(0.94, 0.16, 0.23, pulse), 4.0)
				draw_circle(Vector2(830, 225), 10.0 + 3.0 * absf(sin(intro_anim_time * 4.0)), Color(0.94, 0.16, 0.23, pulse))
			# Passing emergency lights wash across the harbour, matching the alarm change without a video cut.
			for i in range(5):
				var lx: float = fmod(intro_anim_time * 88.0 + float(i) * 285.0, 1400.0) - 60.0
				draw_rect(Rect2(lx, 424, 54, 3), Color(0.95, 0.22, 0.24, 0.22), true)
		"house":
			# Domestic room, rain at the window, radio on a table; temporal breach blooms only after the signal.
			draw_rect(Rect2(35, 54, 1210, 420), Color("#1b2837"), true)
			draw_rect(Rect2(70, 82, 500, 250), Color("#101a29"), true)
			draw_rect(Rect2(92, 97, 455, 216), Color("#25435c"), true)
			draw_rect(Rect2(315, 98, 8, 215), Color("#172d43"), true)
			draw_rect(Rect2(94, 205, 450, 8), Color("#172d43"), true)
			for i in range(24):
				var rx: float = float((i * 47 + int(intro_anim_time * 12.0)) % 450) + 95.0
				var ry: float = 100.0 + float((i * 37) % 200)
				draw_line(Vector2(rx, ry), Vector2(rx - 13.0, ry + 32.0), Color(0.68, 0.82, 0.91, 0.28), 1.0)
			draw_rect(Rect2(55, 385, 600, 26), Color("#5a4438"), true)
			draw_rect(Rect2(82, 410, 18, 70), Color("#362f30"), true)
			draw_rect(Rect2(600, 410, 18, 70), Color("#362f30"), true)
			draw_rect(Rect2(214, 354, 95, 31), Color("#624c39"), true)
			draw_rect(Rect2(232, 345, 57, 10), Color("#9f9d91"), true)
			draw_rect(Rect2(244, 337, 32, 8), Color("#c6b48b"), true)
			if intro_line_index >= 3:
				_draw_temporal_ring(Vector2(894, 345), 72.0, intro_anim_time, Color("#6a95ed"))
				_draw_temporal_ring(Vector2(894, 345), 51.0, -intro_anim_time * 1.2, Color("#91dcea"))
				draw_rect(Rect2(848, 422, 92, 7), Color("#d4ebf3"), true)
		"range":
			# Long firing lanes, moving barriers and a failed Janus safety lock.
			draw_rect(Rect2(0, 105, 1280, 330), Color("#1c2c3e"), true)
			for i in range(7):
				var tx: float = 86.0 + float(i) * 170.0
				draw_rect(Rect2(tx, 145, 78, 185), Color("#34495a"), true)
				draw_rect(Rect2(tx + 9, 155, 60, 164), Color("#6c7b87"), true)
				draw_circle(Vector2(tx + 39, 231), 22, Color("#7d303b"))
				draw_circle(Vector2(tx + 39, 231), 12, Color("#e5d6af"))
				draw_circle(Vector2(tx + 39, 231), 4, Color("#a74348"))
			draw_rect(Rect2(700, 278, 350, 22), Color("#a64c4b"), true)
			draw_rect(Rect2(700, 300, 16, 104), Color("#354a5c"), true)
			draw_rect(Rect2(1034, 300, 16, 104), Color("#354a5c"), true)
			for i in range(13):
				var sx: float = 800.0 + float((i * 53 + int(intro_anim_time * 32.0)) % 230)
				var sy: float = 263.0 + float((i * 17) % 35)
				draw_rect(Rect2(sx, sy, 3, 3), Color("#ffd078") if i % 2 == 0 else Color("#ff795f"), true)
		"medieval":
			# Wet stone battlements and a bridge civilians are still crossing.
			draw_rect(Rect2(0, 95, 1280, 330), Color("#242c39"), true)
			for i in range(15):
				var bx: float = float(i) * 88.0
				draw_rect(Rect2(bx, 96 + float(i % 3) * 12.0, 70, 46), Color("#3a414c"), true)
				draw_line(Vector2(bx, 142), Vector2(bx + 68, 142), Color("#59616a"), 2.0)
			draw_rect(Rect2(0, 405, 1280, 72), Color("#48474a"), true)
			draw_rect(Rect2(135, 375, 1010, 14), Color("#716352"), true)
			for x in range(145, 1140, 76):
				draw_rect(Rect2(float(x), 386, 10, 86), Color("#47434a"), true)
			# Gatehouse silhouette and a warning-red glow beyond the wall.
			draw_rect(Rect2(1010, 80, 170, 325), Color("#303744"), true)
			draw_rect(Rect2(1050, 170, 90, 235), Color("#161c28"), true)
			draw_rect(Rect2(1040, 161, 110, 10), Color("#87494d"), true)
		"future_city":
			for i in range(15):
				var bx: float = float(i) * 91.0
				var h: float = 128.0 + float((i * 53) % 210)
				draw_rect(Rect2(bx, 390.0 - h, 67, h), Color("#14294a"), true)
				for wx in range(int(bx + 9), int(bx + 60), 17):
					for wy in range(int(405.0 - h + 18), 390, 35):
						if (wx + wy + i) % 3 != 0:
							draw_rect(Rect2(float(wx), float(wy), 5, 4), Color("#54b7ca") if (wx + wy) % 2 == 0 else Color("#705ec0"), true)
			draw_rect(Rect2(74, 76, 430, 95), Color("#092037"), true)
			draw_rect(Rect2(88, 91, 402, 66), Color("#183d57"), true)
			draw_string(ThemeDB.fallback_font, Vector2(109, 121), "EVACUATION MODEL // FAILED", HORIZONTAL_ALIGNMENT_LEFT, 360, 15, Color("#b5e9ef"))
			draw_line(Vector2(114, 143), Vector2(430, 100), Color("#ef5f63"), 3.0)
			draw_line(Vector2(430, 100), Vector2(470, 160), Color("#ef5f63"), 3.0)
		"alien_ship":
			# The Choir navigation room: ribbed hull, violet organic machinery and an Earth anchor display.
			for i in range(14):
				var x: float = float(i) * 94.0
				draw_rect(Rect2(x + 15, 60, 18, 390), Color("#302346"), true)
				draw_rect(Rect2(x, 130, 61, 13), Color("#533864"), true)
				draw_rect(Rect2(x + 5, 293, 50, 5), Color("#55b9b5"), true)
			draw_rect(Rect2(385, 116, 505, 238), Color("#080d19"), true)
			draw_rect(Rect2(398, 128, 479, 214), Color("#201a3d"), true)
			draw_circle(Vector2(638, 228), 72, Color("#4a3c70"))
			draw_circle(Vector2(638, 228), 58, Color("#142e4e"))
			draw_colored_polygon(PackedVector2Array([Vector2(618, 178), Vector2(649, 170), Vector2(669, 195), Vector2(651, 211), Vector2(626, 204), Vector2(610, 224), Vector2(590, 210)]), Color("#7ac2c6"))
			draw_string(ThemeDB.fallback_font, Vector2(438, 323), "EARTH // TEMPORAL ANCHOR", HORIZONTAL_ALIGNMENT_LEFT, 420, 16, Color("#9be2e6"))
			for i in range(8):
				var light_x: float = 82.0 + float(i) * 158.0
				var glow: Color = Color("#ff5b61") if fmod(intro_anim_time * 2.6 + float(i), 2.0) < 1.0 else Color("#753247")
				draw_rect(Rect2(light_x, 66, 18, 8), glow, true)
		"lab":
			# Field fabrication workbench, transparent material canisters and unstable power couplings.
			draw_rect(Rect2(0, 375, 1280, 84), Color("#243642"), true)
			for i in range(7):
				var cx: float = 72.0 + float(i) * 165.0
				draw_rect(Rect2(cx, 92, 94, 236), Color("#24485a"), true)
				draw_rect(Rect2(cx + 10, 108, 74, 50), Color("#66ced2" if i % 2 == 0 else "#a07bd0"), true)
				draw_rect(Rect2(cx + 18, 181, 57, 7), Color("#b9c9cc"), true)
				draw_rect(Rect2(cx + 18, 201, 57, 7), Color("#526c7a"), true)
			draw_rect(Rect2(435, 294, 420, 67), Color("#576a72"), true)
			draw_rect(Rect2(470, 265, 350, 29), Color("#93a5a9"), true)
			draw_rect(Rect2(550, 236, 181, 29), Color("#172b39"), true)
			for i in range(15):
				var sx: float = 582.0 + float((i * 31 + int(intro_anim_time * 42.0)) % 150)
				draw_rect(Rect2(sx, 225.0 - float((i * 19) % 22), 3, 4), Color("#ffce73"), true)
		"server":
			for i in range(13):
				var x: float = 35.0 + float(i) * 100.0
				draw_rect(Rect2(x, 54, 72, 423), Color("#202d40"), true)
				draw_rect(Rect2(x + 7, 65, 58, 403), Color("#101b2a"), true)
				for j in range(8):
					var yy: float = 82.0 + float(j) * 45.0
					draw_rect(Rect2(x + 14, yy, 39, 4), Color("#51c3cf" if (i + j) % 3 == 0 else "#7458a5"), true)
					draw_rect(Rect2(x + 15, yy + 10, 5, 5), Color("#b8e4e5"), true)
			draw_rect(Rect2(487, 145, 311, 211), Color("#071522"), true)
			draw_rect(Rect2(500, 158, 285, 185), Color("#132c43"), true)
			draw_string(ThemeDB.fallback_font, Vector2(550, 205), "ARCHIVE CORE", HORIZONTAL_ALIGNMENT_LEFT, 190, 20, Color("#88e0e0"))
			for i in range(7):
				draw_rect(Rect2(526, 224 + float(i) * 15, 230 - float(i % 3) * 23, 4), Color("#6b94c0"), true)
		"evacuation":
			draw_rect(Rect2(0, 350, 1280, 115), Color("#303741"), true)
			draw_rect(Rect2(0, 402, 1280, 4), Color("#b2a47e"), true)
			for i in range(10):
				var bx: float = float(i) * 132.0 + 46.0
				var h: float = 150.0 + float((i * 29) % 120)
				draw_rect(Rect2(bx, 350.0 - h, 94, h), Color("#202b39"), true)
				draw_rect(Rect2(bx + 16, 365.0 - h, 12, 22), Color("#9e454f"), true)
			draw_rect(Rect2(215, 334, 190, 46), Color("#2b424d"), true)
			draw_rect(Rect2(250, 306, 95, 28), Color("#4e6672"), true)
			draw_circle(Vector2(260, 379), 16, Color("#111a23"))
			draw_circle(Vector2(365, 379), 16, Color("#111a23"))
		"briefing":
			# Mission room with map table: characters share a real space instead of being shown as profile cards.
			draw_rect(Rect2(43, 44, 1194, 414), Color("#1a2d40"), true)
			draw_rect(Rect2(65, 68, 1150, 367), Color("#0d1d2e"), true)
			draw_rect(Rect2(315, 103, 650, 178), Color("#112e45"), true)
			for i in range(13):
				draw_line(Vector2(330 + float(i) * 50, 111), Vector2(330 + float(i) * 50, 271), Color(0.36, 0.65, 0.77, 0.22), 1.0)
			for i in range(4):
				draw_line(Vector2(330, 125 + float(i) * 43), Vector2(946, 125 + float(i) * 43), Color(0.36, 0.65, 0.77, 0.22), 1.0)
			draw_circle(Vector2(640, 190), 48, Color("#376b86"))
			draw_circle(Vector2(640, 190), 38, Color("#142e48"))
			draw_line(Vector2(521, 247), Vector2(610, 176), Color("#ee6262"), 3.0)
			draw_line(Vector2(610, 176), Vector2(766, 218), Color("#78dbe0"), 3.0)
			draw_rect(Rect2(0, 405, 1280, 64), Color("#26394a"), true)
			for i in range(7):
				draw_rect(Rect2(115 + float(i) * 150.0, 418, 105, 8), Color("#406981"), true)
	# Retrieval gates appear inside the scene at the emotional turning point, not as a UI transition.
	if intro_scene_index >= 1 and intro_scene_index <= 8 and intro_visual != "house":
		var active_scene: Dictionary = opening_scenes[intro_scene_index]
		var active_lines: Array = active_scene.get("lines", [])
		if not active_lines.is_empty() and intro_line_index >= active_lines.size() - 1:
			var portal_tint: Color = Color("#8bcbd9") if intro_visual in ["range", "lab", "future_city"] else Color("#a38be8")
			var portal_x: float = 906.0 if intro_visual not in ["medieval", "alien_ship"] else 1000.0
			_draw_temporal_ring(Vector2(portal_x, 354.0), 44.0, intro_anim_time, portal_tint)
	# Physical floor and screen-framing elements; the lower dialogue panel overlays, it does not replace the scene.
	draw_rect(Rect2(0, 480, 1280, 66), Color("#202e3b"), true)
	draw_rect(Rect2(0, 480, 1280, 4), Color("#627c8d"), true)
	for x in range(0, 1280, 128):
		draw_rect(Rect2(float(x), 495, 74, 25), Color("#293c49"), true)
		draw_line(Vector2(float(x), 524), Vector2(float(x + 128), 524), Color("#344c5b"), 2.0)
	# Character is staged inside the environment, not in a floating profile card.
	if intro_scene_index >= 0 and intro_scene_index < opening_scenes.size():
		var scene_data: Dictionary = opening_scenes[intro_scene_index]
		var hero_id: String = str(scene_data.get("hero_id", ""))
		if not hero_id.is_empty():
			var hero_texture := load("res://assets/characters/%s_atlas.png" % hero_id) as Texture2D
			if hero_texture != null:
				var src_size: Vector2 = hero_texture.get_size() / 8.0
				var hero_x: float = 600.0
				match intro_visual:
					"house": hero_x = 408.0
					"range": hero_x = 578.0
					"medieval": hero_x = 570.0
					"future_city": hero_x = 540.0
					"alien_ship": hero_x = 565.0
					"lab": hero_x = 430.0
					"server": hero_x = 585.0
					"evacuation": hero_x = 510.0
				draw_texture_rect_region(hero_texture, Rect2(hero_x, 390, 128, 128), Rect2(Vector2.ZERO, src_size))
		else:
			var roster_ids: Array[String] = ["veteran", "alex", "kael", "ren", "veyr", "mira", "nyx", "mara"]
			for i in range(roster_ids.size()):
				var roster_texture := load("res://assets/characters/%s_atlas.png" % roster_ids[i]) as Texture2D
				if roster_texture != null:
					var cell: Vector2 = roster_texture.get_size() / 8.0
					draw_texture_rect_region(roster_texture, Rect2(112 + float(i) * 143.0, 361, 78, 78), Rect2(Vector2.ZERO, cell))
	# Red alarm pixels and CRT scan bands keep the cinematic in the same stylised medium as gameplay.
	for i in range(18):
		var lamp_x: float = 48.0 + float(i) * 69.0
		var pulse: float = 0.55 + 0.45 * absf(sin(intro_anim_time * 3.2 + float(i) * 0.7))
		draw_rect(Rect2(lamp_x, 59, 10, 4), Color(0.9, 0.22, 0.26, pulse), true)
	for y in range(20, 545, 5):
		draw_rect(Rect2(0, float(y), 1280, 1), Color(0.0, 0.0, 0.0, 0.075), true)
	draw_rect(Rect2(0, 0, 1280, 12), Color("#02050a"), true)
	draw_rect(Rect2(0, 540, 1280, 11), Color("#02050a"), true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_temporal_ring(center: Vector2, radius: float, anim_time: float, tint: Color) -> void:
	for ring_index in range(3):
		var ring_radius: float = radius + float(ring_index) * 8.0
		var alpha: float = 0.48 + 0.22 * absf(sin(anim_time * 2.0 + float(ring_index)))
		draw_arc(center, ring_radius, anim_time + float(ring_index) * 0.8, anim_time + PI * 1.45 + float(ring_index) * 0.8, 42, Color(tint.r, tint.g, tint.b, alpha), 3.0, false)
	for i in range(12):
		var angle: float = anim_time * 0.8 + float(i) * TAU / 12.0
		var pt: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius
		draw_rect(Rect2(roundf(pt.x) - 2.0, roundf(pt.y) - 2.0, 4, 4), Color("#d7faff"), true)

func _parallax_x(anchor_x: float, focus_x: float, ratio: float) -> float:
	return roundf(focus_x + (anchor_x - focus_x) * ratio)

func _draw_stage_backdrop(origin: float, typ: String, stage_id: int, focus_x: float, visible_left: float, visible_right: float) -> void:
	# Distinct parallax layers create environmental depth like the reference without borrowing its art.
	match typ:
		"city":
			for i in range(54):
				var ax: float = origin + float(i) * 245.0 + float((i * 31 + stage_id * 17) % 50)
				var x: float = _parallax_x(ax, focus_x, 0.18)
				if x < visible_left - 180.0 or x > visible_right + 180.0:
					continue
				var h: float = 115.0 + float((i * 37 + stage_id * 11) % 135)
				var w: float = 86.0 + float((i * 19) % 45)
				draw_rect(Rect2(x, 355.0 - h, w, h), Color("#112235"), true)
				draw_rect(Rect2(x + 7, 355.0 - h - 5, w - 14, 5), Color("#1b3146"), true)
				for wx in range(int(x + 12), int(x + w - 8), 23):
					for wy in range(int(365.0 - h), 345, 31):
						if (wx + wy + i) % 4 != 0:
							draw_rect(Rect2(float(wx), float(wy), 5, 7), Color("#536b7b") if (wx + wy) % 3 else Color("#986550"), true)
		"jungle":
			for i in range(58):
				var ax: float = origin + float(i) * 222.0 + float((i * 23 + stage_id * 13) % 38)
				var x: float = _parallax_x(ax, focus_x, 0.2)
				if x < visible_left - 160.0 or x > visible_right + 160.0:
					continue
				var crown_y: float = 135.0 + float((i * 29 + stage_id * 7) % 95)
				draw_rect(Rect2(x + 26, crown_y + 30, 13, FLOOR_Y - crown_y), Color("#122a28"), true)
				draw_rect(Rect2(x - 19, crown_y + 17, 104, 30), Color("#1d3c31"), true)
				draw_rect(Rect2(x - 35, crown_y + 5, 125, 25), Color("#234936"), true)
				draw_rect(Rect2(x + 1, crown_y - 6, 71, 24), Color("#2a543b"), true)
				if i % 4 == 0:
					draw_line(Vector2(x + 37, crown_y + 37), Vector2(x + 63, crown_y + 126), Color("#3e6648"), 3.0)
					draw_rect(Rect2(x + 61, crown_y + 122, 6, 12), Color("#ba9c61"), true)
		"road":
			for i in range(22):
				var ax: float = origin + float(i) * 590.0
				var x: float = _parallax_x(ax, focus_x, 0.2)
				if x < visible_left - 250.0 or x > visible_right + 250.0:
					continue
				draw_colored_polygon(PackedVector2Array([Vector2(x - 100, 382), Vector2(x + 40, 285 + float((i * 31) % 60)), Vector2(x + 210, 382)]), Color("#243443"))
				draw_rect(Rect2(x + 28, 287, 9, 95), Color("#293f4d"), true)
				draw_rect(Rect2(x + 4, 311, 56, 4), Color("#3c5561"), true)
		"alien_base", "major_ship", "mothership", "fleet_jump":
			for i in range(40):
				var ax: float = origin + float(i) * 336.0
				var x: float = _parallax_x(ax, focus_x, 0.24)
				if x < visible_left - 150.0 or x > visible_right + 150.0:
					continue
				var rib: Color = Color("#25273d") if typ == "alien_base" else Color("#1f3041")
				draw_rect(Rect2(x, 74, 19, 450), rib, true)
				draw_rect(Rect2(x + 19, 110, 95, 5), Color("#3b465d"), true)
				draw_rect(Rect2(x + 34, 180, 44, 4), Color("#704a8b"), true)
				for led in range(3):
					var led_color: Color = Color("#df5556") if (i + led + stage_id) % 4 == 0 else Color("#4e9eaa")
					draw_rect(Rect2(x + 34 + float(led) * 13.0, 229.0 + float(led) * 29.0, 7, 4), led_color, true)
		"airbase":
			for i in range(16):
				var ax: float = origin + float(i) * 730.0
				var x: float = _parallax_x(ax, focus_x, 0.27)
				if x < visible_left - 280.0 or x > visible_right + 280.0:
					continue
				draw_rect(Rect2(x, 295, 240, 153), Color("#1c2e3e"), true)
				draw_rect(Rect2(x + 17, 318, 204, 99), Color("#263d4f"), true)
				draw_rect(Rect2(x + 24, 326, 190, 7), Color("#6f8290"), true)
				draw_rect(Rect2(x + 112, 334, 8, 82), Color("#172838"), true)
		"flying", "flight_out":
			for i in range(58):
				var ax: float = origin + float(i) * 250.0
				var x: float = _parallax_x(ax, focus_x, 0.19)
				if x < visible_left - 80.0 or x > visible_right + 80.0:
					continue
				var y: float = 42.0 + float((i * 73 + stage_id * 21) % 300)
				draw_rect(Rect2(x, y, 2 + i % 3, 2 + i % 2), Color("#829ebc"), true)
			for i in range(12):
				var ax2: float = origin + float(i) * 1050.0 + 310.0
				var x2: float = _parallax_x(ax2, focus_x, 0.3)
				if x2 < visible_left - 300.0 or x2 > visible_right + 300.0:
					continue
				draw_rect(Rect2(x2, 135 + float(i % 3) * 64, 145, 18), Color("#182d42"), true)
				draw_rect(Rect2(x2 + 17, 124 + float(i % 3) * 64, 78, 10), Color("#294b61"), true)
		"asteroid":
			for i in range(26):
				var ax: float = origin + float(i) * 520.0 + float((i * 17) % 130)
				var x: float = _parallax_x(ax, focus_x, 0.3)
				if x < visible_left - 220.0 or x > visible_right + 220.0:
					continue
				var y: float = 112.0 + float((i * 67 + stage_id * 29) % 235)
				var sz: float = 25.0 + float((i * 13) % 42)
				draw_colored_polygon(PackedVector2Array([Vector2(x - sz, y - 8), Vector2(x - sz * 0.45, y - sz), Vector2(x + sz * 0.8, y - sz * 0.66), Vector2(x + sz, y + 6), Vector2(x + sz * 0.35, y + sz * 0.72), Vector2(x - sz * 0.62, y + sz * 0.5)]), Color("#263448"))
				draw_line(Vector2(x - sz * 0.45, y - sz * 0.55), Vector2(x + sz * 0.45, y - 4), Color("#49566b"), 3.0)

func _draw_stage_foreground_props(origin: float, typ: String, stage_id: int, focus_x: float, visible_left: float, visible_right: float) -> void:
	# Deliberate environment landmarks appear every few screens, so the level reads as a place players travel through.
	for i in range(18):
		var anchor: float = origin + 330.0 + float(i) * 720.0 + float((i * 83 + stage_id * 17) % 110)
		if anchor < visible_left - 180.0 or anchor > visible_right + 180.0:
			continue
		match typ:
			"city":
				if i % 3 == 0:
					# Damaged evacuation barricade and blinking signal beacon.
					draw_rect(Rect2(anchor, 468, 86, 32), Color("#333d48"), true)
					draw_rect(Rect2(anchor + 6, 473, 74, 5), Color("#c8a760"), true)
					draw_rect(Rect2(anchor + 17, 487, 7, 6), Color("#e05c54"), true)
				elif i % 3 == 1:
					# Broken street light / signal.
					draw_rect(Rect2(anchor + 20, 388, 7, 111), Color("#354554"), true)
					draw_rect(Rect2(anchor + 5, 383, 39, 9), Color("#566b76"), true)
					draw_rect(Rect2(anchor + 7, 384, 10, 5), Color("#e65b58"), true)
				else:
					# Burned-out car silhouette.
					draw_rect(Rect2(anchor, 476, 112, 24), Color("#171f2a"), true)
					draw_rect(Rect2(anchor + 18, 463, 52, 15), Color("#273747"), true)
					draw_rect(Rect2(anchor + 15, 494, 18, 11), Color("#080d12"), true)
					draw_rect(Rect2(anchor + 79, 494, 18, 11), Color("#080d12"), true)
			"road":
				draw_rect(Rect2(anchor, 414, 96, 72), Color("#25313c"), true)
				draw_rect(Rect2(anchor + 8, 426, 80, 10), Color("#647784"), true)
				draw_rect(Rect2(anchor + 22, 446, 42, 3), Color("#d7b95f"), true)
				draw_rect(Rect2(anchor + 14, 484, 17, 12), Color("#111821"), true)
				draw_rect(Rect2(anchor + 66, 484, 17, 12), Color("#111821"), true)
			"jungle":
				# Foreground fern clusters and vine ends keep the jungle layered but leave sprite silhouettes readable.
				draw_rect(Rect2(anchor + 10, 504, 5, 25), Color("#37553a"), true)
				for leaf in range(4):
					draw_colored_polygon(PackedVector2Array([Vector2(anchor + 12, 514 - float(leaf) * 4), Vector2(anchor - 3 - float(leaf % 2) * 4, 504 - float(leaf) * 7), Vector2(anchor + 16, 508 - float(leaf) * 3)]), Color("#2e6642"))
				draw_line(Vector2(anchor + 47, 320), Vector2(anchor + 58, 409), Color("#3b6345"), 2.0)
				draw_rect(Rect2(anchor + 55, 407, 5, 7), Color("#c1a16b"), true)
			"alien_base", "major_ship", "mothership", "fleet_jump":
				draw_rect(Rect2(anchor, 448, 85, 52), Color("#1a2634"), true)
				draw_rect(Rect2(anchor + 5, 455, 75, 7), Color("#3d5164"), true)
				draw_rect(Rect2(anchor + 12, 466, 61, 5), Color("#734e8d"), true)
				var alarm: Color = Color("#f45f66") if fmod(world_anim_time * 2.5 + float(i), 2.0) < 1.0 else Color("#742d43")
				draw_rect(Rect2(anchor + 66, 430, 7, 8), alarm, true)
			"airbase":
				draw_rect(Rect2(anchor, 464, 84, 36), Color("#334555"), true)
				draw_rect(Rect2(anchor + 8, 453, 66, 11), Color("#4d6372"), true)
				draw_rect(Rect2(anchor + 16, 467, 52, 4), Color("#e0bf70"), true)
			"flying", "flight_out":
				draw_rect(Rect2(anchor, 200 + float(i % 4) * 54, 46, 9), Color("#54738d"), true)
				draw_rect(Rect2(anchor + 12, 194 + float(i % 4) * 54, 19, 6), Color("#83c8d1"), true)
			"asteroid":
				draw_rect(Rect2(anchor, 286 + float(i % 3) * 48, 3, 3), Color("#94b4c7"), true)
	# Big boss-approach frame at the last combat screen, like a visual punctuation before the encounter.
	var arena_x: float = origin + 8600.0
	if arena_x > visible_left - 500.0 and arena_x < visible_right + 500.0:
		draw_rect(Rect2(arena_x, 164, 18, FLOOR_Y - 164), Color("#1b2a39"), true)
		draw_rect(Rect2(arena_x + 18, 164, 585, 9), Color("#3a4e5d"), true)
		draw_rect(Rect2(arena_x + 28, 180, 8, 324), Color("#4a4f59"), true)
		draw_rect(Rect2(arena_x + 580, 180, 8, 324), Color("#4a4f59"), true)
		for i in range(9):
			var blink: Color = Color("#ff6c61") if fmod(world_anim_time * 3.0 + float(i), 2.0) < 1.0 else Color("#763545")
			draw_rect(Rect2(arena_x + 38 + float(i) * 60.0, 190, 14, 5), blink, true)

func _draw_stage_atmosphere(origin: float, typ: String, stage_id: int, focus_x: float, visible_left: float, visible_right: float) -> void:
	# Small pixel clusters, colour accents and drifting environmental particles give each long sector a readable mood.
	if typ == "city":
		for i in range(22):
			var ax: float = origin + float(i) * 510.0 + float((i * 37 + stage_id * 19) % 180)
			var x: float = _parallax_x(ax, focus_x, 0.62)
			if x < visible_left - 30.0 or x > visible_right + 30.0:
				continue
			var y: float = 82.0 + float((i * 29 + stage_id * 13) % 300)
			var flicker: float = 0.45 + 0.55 * absf(sin(world_anim_time * 2.1 + float(i)))
			draw_rect(Rect2(x, y, 3, 3), Color(0.95, 0.31, 0.29, flicker), true)
	elif typ == "jungle":
		# Mist bands drift slowly through the understory. Keep them translucent so projectiles remain readable.
		for i in range(9):
			var ax: float = origin + float(i) * 830.0 + fmod(world_anim_time * (12.0 + float(i % 3) * 5.0), 260.0)
			var x: float = _parallax_x(ax, focus_x, 0.55)
			if x < visible_left - 220.0 or x > visible_right + 220.0:
				continue
			var my: float = 278.0 + float((i * 31 + stage_id * 9) % 125)
			draw_rect(Rect2(x, my, 155.0, 4.0), Color(0.38, 0.67, 0.63, 0.07), true)
			draw_rect(Rect2(x + 28.0, my - 5.0, 87.0, 3.0), Color(0.48, 0.78, 0.67, 0.06), true)
	elif typ in ["alien_base", "major_ship", "mothership", "fleet_jump"]:
		for i in range(20):
			var ax: float = origin + float(i) * 430.0 + float((i * 23) % 90)
			var x: float = _parallax_x(ax, focus_x, 0.7)
			if x < visible_left - 18.0 or x > visible_right + 18.0:
				continue
			var y: float = 158.0 + float((i * 47 + stage_id * 17) % 310)
			var glow: Color = Color("#e45f6c") if i % 4 == 0 else Color("#55c5d0")
			draw_rect(Rect2(x, y, 3.0, 3.0), Color(glow.r, glow.g, glow.b, 0.38 + 0.35 * absf(sin(world_anim_time * 2.4 + float(i)))), true)
	elif typ in ["flying", "flight_out", "asteroid"]:
		for i in range(30):
			var ax: float = origin + float(i) * 280.0 + float((i * 19) % 100)
			var x: float = _parallax_x(ax, focus_x, 0.8) - fmod(world_anim_time * (22.0 + float(i % 5) * 4.0), 90.0)
			if x < visible_left - 20.0 or x > visible_right + 20.0:
				continue
			var y: float = 65.0 + float((i * 61 + stage_id * 23) % 300)
			draw_rect(Rect2(x, y, 2.0 + float(i % 3), 2.0), Color(0.61, 0.82, 0.97, 0.4), true)

func _draw_boss_wreck(origin: float, typ: String) -> void:
	var x: float = origin + 9200.0
	var armour: Color = Color("#6d4b4a")
	if typ in ["road", "airbase", "flying", "flight_out"]:
		armour = Color("#485c67")
	elif typ == "jungle":
		armour = Color("#3e5640")
	draw_rect(Rect2(x - 63, FLOOR_Y - 30, 110, 22), Color("#141c24"), true)
	draw_rect(Rect2(x - 48, FLOOR_Y - 47, 63, 19), armour, true)
	draw_rect(Rect2(x - 22, FLOOR_Y - 55, 32, 8), Color("#3e3544"), true)
	for i in range(6):
		var px: float = x - 47 + float(i) * 17.0
		var py: float = FLOOR_Y - 51 - float((i * 11) % 23)
		draw_rect(Rect2(px, py, 3, 4), Color("#ffb66b") if fmod(world_anim_time * 4.0 + float(i), 2.0) < 1.0 else Color("#83484e"), true)


func _draw_vehicle(pos: Vector2) -> void:
	draw_rect(Rect2(pos.x - 42.0, pos.y - 34.0, 84.0, 29.0), Color("#2a3b3f"), true)
	draw_rect(Rect2(pos.x - 30.0, pos.y - 48.0, 43.0, 16.0), Color("#61766d"), true)
	draw_rect(Rect2(pos.x - 22.0, pos.y - 44.0, 22.0, 9.0), Color("#8cc3cb"), true)
	draw_rect(Rect2(pos.x + 14.0, pos.y - 43.0, 29.0, 6.0), Color("#d0c9ab"), true)
	for wheel_x in [-27.0, 23.0]:
		draw_rect(Rect2(pos.x + wheel_x, pos.y - 9.0, 17.0, 9.0), Color("#111820"), true)
	draw_rect(Rect2(pos.x + 36.0, pos.y - 45.0, 7.0, 4.0), Color("#f1cf80"), true)

func _draw_aircraft(pos: Vector2) -> void:
	draw_rect(Rect2(pos.x - 35.0, pos.y - 18.0, 74.0, 18.0), Color("#647c8a"), true)
	draw_rect(Rect2(pos.x - 8.0, pos.y - 31.0, 33.0, 13.0), Color("#829eac"), true)
	draw_rect(Rect2(pos.x - 24.0, pos.y - 25.0, 25.0, 7.0), Color("#4f6d7c"), true)
	draw_rect(Rect2(pos.x + 18.0, pos.y - 27.0, 20.0, 5.0), Color("#89e1de"), true)
	draw_rect(Rect2(pos.x - 35.0, pos.y - 6.0, 10.0, 6.0), Color("#344c61"), true)
