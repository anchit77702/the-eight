class_name SquadCompanion
extends CharacterBody2D

const GRAVITY: float = 1100.0
const WALK_SPEED: float = 152.0
const RUN_SPEED: float = 236.0
const JUMP_SPEED: float = -430.0
const DOUBLE_JUMP_SPEED: float = -405.0
const MAGAZINE_CAPACITY: int = 8
const CHARACTER_ATLASES: Dictionary = {
	"veteran": "res://assets/characters/veteran_atlas.png",
	"alex": "res://assets/characters/alex_atlas.png",
	"kael": "res://assets/characters/kael_atlas.png",
	"ren": "res://assets/characters/ren_atlas.png",
	"veyr": "res://assets/characters/veyr_atlas.png",
	"mira": "res://assets/characters/mira_atlas.png",
	"nyx": "res://assets/characters/nyx_atlas.png",
	"mara": "res://assets/characters/mara_atlas.png"
}
const DISPLAY_NAMES: Dictionary = {
	"veteran": "THE VETERAN", "alex": "ALEX", "kael": "KAEL", "ren": "REN",
	"veyr": "VEYR", "mira": "MIRA", "nyx": "NYX", "mara": "MARA"
}
const FRAME_COUNTS: Dictionary = {
	"veteran": [6, 8, 7, 6, 6, 6, 4, 6], "alex": [6, 6, 6, 6, 6, 6, 6, 6],
	"kael": [6, 6, 6, 6, 6, 6, 4, 6], "ren": [6, 6, 6, 6, 6, 6, 6, 6],
	"veyr": [6, 6, 6, 6, 6, 6, 6, 6], "mira": [5, 5, 5, 5, 5, 5, 5, 5],
	"nyx": [6, 6, 6, 6, 6, 6, 6, 6], "mara": [6, 6, 6, 6, 6, 6, 6, 6]
}

@export var character_id: String = "alex"
@export var follow_slot: int = 0
var leader: Node2D
var move_speed: float = WALK_SPEED
var facing: int = 1
var health: int = 70
var max_health: int = 70
var ammo_in_mag: int = MAGAZINE_CAPACITY
var reserve_ammo: int = 48
var fire_cooldown: float = 0.5
var melee_cooldown: float = 0.0
var reload_cooldown: float = 0.0
var reloading_ai: bool = false
var mounted_support: bool = false
var downed_time: float = 0.0
var jumps_remaining: int = 2
var follow_jump_cooldown: float = 0.0
var animation_name: String = "idle"
var animation_row: int = 0
var animation_frame: int = 0
var animation_clock: float = 0.0
var fire_flash: float = 0.0
var sprite_node: Sprite2D
@onready var collision_node: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("squad_allies")
	collision_layer = 2
	collision_mask = 5
	texture_setup()
	leader = get_tree().get_first_node_in_group("player") as Node2D

func set_mounted_support(enabled: bool, seat_index: int = -1) -> void:
	mounted_support = enabled
	if enabled:
		follow_slot = maxi(0, seat_index)
		velocity = Vector2.ZERO

func texture_setup() -> void:
	var atlas_path: String = str(CHARACTER_ATLASES.get(character_id, CHARACTER_ATLASES["alex"]))
	var atlas := load(atlas_path) as Texture2D
	sprite_node = Sprite2D.new()
	sprite_node.name = "Sprite2D"
	sprite_node.texture = atlas
	sprite_node.hframes = 8
	sprite_node.vframes = 8
	sprite_node.position = Vector2(0, -30)
	sprite_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite_node)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(leader):
		leader = get_tree().get_first_node_in_group("player") as Node2D
	if not is_instance_valid(leader):
		return
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	melee_cooldown = maxf(0.0, melee_cooldown - delta)
	reload_cooldown = maxf(0.0, reload_cooldown - delta)
	fire_flash = maxf(0.0, fire_flash - delta)
	follow_jump_cooldown = maxf(0.0, follow_jump_cooldown - delta)
	if downed_time > 0.0:
		downed_time -= delta
		if downed_time <= 0.0:
			health = max_health
			global_position = leader.global_position + Vector2(-28.0 * float(follow_slot + 1), 0.0)
			velocity = Vector2.ZERO
			visible = true
			collision_node.set_deferred("disabled", false)
			_show_respawn_fx()
		return

	if mounted_support:
		# During road/flight stages the companion remains visually aboard the player's vehicle.
		global_position = leader.global_position + Vector2(-25.0 + float(follow_slot) * 18.0, -6.0)
		velocity = Vector2.ZERO
		var mounted_phase: Variant = get_tree().current_scene.get("current_phase") if get_tree().current_scene != null else null
		var mounted_target: Node2D = _find_target_enemy() if str(mounted_phase) == "COMBAT" else null
		if is_instance_valid(mounted_target):
			facing = 1 if mounted_target.global_position.x >= global_position.x else -1
			if ammo_in_mag <= 0 and reserve_ammo > 0 and not reloading_ai:
				reloading_ai = true
				reload_cooldown = 1.25
			if reloading_ai and reload_cooldown <= 0.0:
				var needed: int = MAGAZINE_CAPACITY - ammo_in_mag
				var loaded: int = mini(needed, reserve_ammo)
				ammo_in_mag += loaded
				reserve_ammo -= loaded
				reloading_ai = false
			elif ammo_in_mag > 0 and fire_cooldown <= 0.0 and absf(mounted_target.global_position.x - global_position.x) < 520.0:
				_fire_at(mounted_target)
		_update_animation(delta, mounted_target != null)
		queue_redraw()
		return

	var player_facing: int = int(leader.get("facing")) if leader.get("facing") != null else 1
	var follow_distance: float = 52.0 + float(follow_slot) * 52.0
	var desired_x: float = leader.global_position.x - float(player_facing) * follow_distance
	var dy: float = leader.global_position.y - global_position.y
	# If the leader has entered the lower tunnel, route the AI toward the closest actual
	# floor opening in this stage instead of repeatedly walking into the solid surface.
	if dy > 62.0 and global_position.y < leader.global_position.y - 60.0:
		var scene_root := get_tree().current_scene
		var origin_value: Variant = scene_root.get("section_origin") if scene_root != null else null
		var stage_origin: float = float(origin_value) if origin_value != null else 0.0
		var closest_entry: Node2D = null
		var best_entry_distance: float = INF
		for entry in get_tree().get_nodes_in_group("lane_openings"):
			if not is_instance_valid(entry) or not (entry is Node2D):
				continue
			var entry_node: Node2D = entry as Node2D
			if entry_node.global_position.x < stage_origin or entry_node.global_position.x > stage_origin + 12800.0:
				continue
			var entry_distance: float = absf(entry_node.global_position.x - leader.global_position.x)
			if entry_distance < best_entry_distance:
				best_entry_distance = entry_distance
				closest_entry = entry_node
		if is_instance_valid(closest_entry):
			desired_x = closest_entry.global_position.x
	var dx: float = desired_x - global_position.x
	var grounded_before_move: bool = is_on_floor()
	if grounded_before_move:
		jumps_remaining = 2
	else:
		velocity.y += GRAVITY * delta
	# Companions can use a second jump to keep up with the player's upper-lane route.
	if follow_jump_cooldown <= 0.0 and absf(dx) < 230.0:
		if grounded_before_move and dy < -34.0:
			velocity.y = JUMP_SPEED
			jumps_remaining = 1
			follow_jump_cooldown = 0.22
		elif not grounded_before_move and dy < -95.0 and jumps_remaining > 0:
			velocity.y = DOUBLE_JUMP_SPEED
			jumps_remaining -= 1
			follow_jump_cooldown = 0.30

	if absf(dx) > 26.0:
		var move_dir: float = signf(dx)
		facing = 1 if (leader.global_position.x - global_position.x) > 0.0 else -1
		var catchup_speed: float = RUN_SPEED if absf(dx) > 170.0 else WALK_SPEED
		velocity.x = move_toward(velocity.x, move_dir * catchup_speed, 1300.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 1700.0 * delta)

	var phase_value: Variant = get_tree().current_scene.get("current_phase") if get_tree().current_scene != null else null
	var combat_active: bool = str(phase_value) == "COMBAT"
	var target_enemy: Node2D = _find_target_enemy() if combat_active else null
	if is_instance_valid(target_enemy):
		var enemy_dx: float = target_enemy.global_position.x - global_position.x
		var enemy_dy: float = target_enemy.global_position.y - global_position.y
		if enemy_dx != 0.0:
			facing = 1 if enemy_dx > 0.0 else -1
		if absf(enemy_dx) < 54.0 and absf(enemy_dy) < 48.0 and melee_cooldown <= 0.0:
			if target_enemy.has_method("take_damage"):
				target_enemy.call("take_damage", 14 if character_id != "mara" and character_id != "kael" else 18)
			melee_cooldown = 1.05
		elif absf(enemy_dx) < 460.0 and absf(enemy_dy) < 230.0:
			velocity.x = move_toward(velocity.x, 0.0, 780.0 * delta)
			if ammo_in_mag <= 0 and not reloading_ai and reserve_ammo > 0:
				reloading_ai = true
				reload_cooldown = 1.3
			if reloading_ai and reload_cooldown <= 0.0:
				var needed: int = MAGAZINE_CAPACITY - ammo_in_mag
				var loaded: int = mini(needed, reserve_ammo)
				ammo_in_mag += loaded
				reserve_ammo -= loaded
				reloading_ai = false
			elif ammo_in_mag > 0 and not reloading_ai and fire_cooldown <= 0.0:
				_fire_at(target_enemy)
	move_and_slide()
	_update_animation(delta, target_enemy != null)
	queue_redraw()

func _find_target_enemy() -> Node2D:
	var nearest: Node2D = null
	var best_distance: float = 520.0
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate) or not candidate.has_method("take_damage"):
			continue
		var offset: Vector2 = (candidate as Node2D).global_position - global_position
		if absf(offset.y) > 230.0:
			continue
		var distance: float = offset.length()
		if distance < best_distance:
			best_distance = distance
			nearest = candidate as Node2D
	return nearest

func _fire_at(target_enemy: Node2D) -> void:
	if not is_instance_valid(target_enemy):
		return
	var shot_origin: Vector2 = global_position + Vector2(25.0 * float(facing), -30.0)
	var target_point: Vector2 = target_enemy.global_position + Vector2(0.0, -22.0)
	var shot_direction: Vector2 = (target_point - shot_origin).normalized()
	var alien_style: bool = character_id == "veyr" or character_id == "ren"
	var scene_root := get_tree().current_scene
	if scene_root != null and scene_root.has_method("spawn_projectile"):
		scene_root.call("spawn_projectile", shot_origin, shot_direction, 920.0 if alien_style else 1040.0, 12 if not alien_style else 14, "player", self, Color("#72f5e4") if alien_style else Color("#ffd16e"))
	ammo_in_mag -= 1
	fire_cooldown = 0.42 if character_id in ["mara", "kael"] else 0.32
	fire_flash = 0.08

func _update_animation(delta: float, has_target: bool) -> void:
	var desired: String = "idle"
	if not is_on_floor():
		desired = "jump"
	elif fire_flash > 0.0:
		desired = "shoot"
	elif absf(velocity.x) > 170.0:
		desired = "run"
	elif absf(velocity.x) > 15.0:
		desired = "walk"
	elif has_target and melee_cooldown > 0.82:
		desired = "melee"
	var rows: Dictionary = {"idle": 0, "walk": 1, "run": 2, "jump": 3, "shoot": 4, "melee": 5}
	var row: int = int(rows[desired])
	if row != animation_row:
		animation_row = row
		animation_frame = 0
		animation_clock = 0.0
	else:
		animation_clock += delta
		if animation_clock >= (0.09 if desired == "run" else 0.16 if desired == "idle" else 0.12):
			animation_clock = 0.0
			var counts: Array = FRAME_COUNTS.get(character_id, FRAME_COUNTS["alex"])
			animation_frame = (animation_frame + 1) % maxi(1, int(counts[animation_row]))
	if sprite_node != null:
		var count_array: Array = FRAME_COUNTS.get(character_id, FRAME_COUNTS["alex"])
		sprite_node.frame_coords = Vector2i(mini(animation_frame, int(count_array[animation_row]) - 1), animation_row)
		sprite_node.flip_h = facing < 0

func take_damage(amount: int) -> void:
	if downed_time > 0.0:
		return
	health = maxi(0, health - amount)
	if health <= 0:
		downed_time = 4.5
		visible = false
		velocity = Vector2.ZERO
		collision_node.set_deferred("disabled", true)

func _show_respawn_fx() -> void:
	queue_redraw()

func _draw() -> void:
	if fire_flash > 0.0:
		draw_rect(Rect2(24.0 * facing, -32, 12, 6), Color("#172330"), true)
		draw_rect(Rect2(27.0 * facing, -31, 7, 4), Color("#fff5c8"), true)
	if downed_time > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(-18, -55), "DOWN", HORIZONTAL_ALIGNMENT_LEFT, 45.0, 10, Color("#ff8c82"))
