class_name EnemyUnit
extends CharacterBody2D

signal defeated(world_position: Vector2)

const GRAVITY: float = 1100.0
@export var max_health: int = 54
@export var patrol_range: float = 100.0
@export var move_speed: float = 44.0
@export var enemy_style: String = "alien"
@export var can_drop_weapon: bool = true
@export_range(0.0, 0.85, 0.05) var dodge_skill: float = 0.3
@export_enum("rifle", "skirmisher", "raider") var combat_role: String = "rifle"

var health: int = 54
var direction: int = -1
var home_x: float = 0.0
var attack_cooldown: float = 0.65
var aim_time: float = 0.0
var attack_flash_time: float = 0.0
var hit_flash_time: float = 0.0
var dodge_cooldown: float = 0.0
var evade_time: float = 0.0
var evade_mode: String = "none" # none, duck, jump, sidestep
var evade_direction: float = 1.0
var considered_projectile_ids: Dictionary = {}
var player_ref: Node2D
var defeated_flag: bool = false
var _standing_shape: Shape2D
var _crouch_shape: RectangleShape2D
@onready var hit_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("enemies")
	health = max_health
	home_x = global_position.x
	player_ref = get_tree().get_first_node_in_group("player") as Node2D
	if hit_shape.shape != null:
		_standing_shape = hit_shape.shape.duplicate() as Shape2D
	_crouch_shape = RectangleShape2D.new()
	_crouch_shape.size = Vector2(18.0, 20.0)

func _physics_process(delta: float) -> void:
	if defeated_flag:
		return
	if not is_instance_valid(player_ref):
		player_ref = get_tree().get_first_node_in_group("player") as Node2D
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	attack_flash_time = maxf(0.0, attack_flash_time - delta)
	hit_flash_time = maxf(0.0, hit_flash_time - delta)
	dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
	if aim_time > 0.0:
		aim_time -= delta
		if aim_time <= 0.0:
			_fire_at_player()

	if evade_time > 0.0:
		evade_time -= delta
		if evade_mode == "duck":
			velocity.x = move_toward(velocity.x, 0.0, move_speed * 4.0 * delta)
		elif evade_mode == "jump":
			velocity.x = move_toward(velocity.x, evade_direction * move_speed * 0.72, move_speed * 2.2 * delta)
		elif evade_mode == "sidestep":
			velocity.x = move_toward(velocity.x, evade_direction * move_speed * 2.0, move_speed * 3.0 * delta)
		if evade_time <= 0.0:
			evade_mode = "none"
			_restore_standing_shape()
	else:
		_try_dodge_incoming_shot()
		if evade_time <= 0.0:
			if global_position.x < home_x - patrol_range:
				direction = 1
			elif global_position.x > home_x + patrol_range:
				direction = -1
			velocity.x = move_toward(velocity.x, move_speed * float(direction), move_speed * 5.0 * delta)

	if is_instance_valid(player_ref):
		var diff: Vector2 = player_ref.global_position - global_position
		if diff.x != 0.0:
			direction = 1 if diff.x > 0.0 else -1
		if attack_cooldown <= 0.0 and aim_time <= 0.0 and evade_time <= 0.0:
			if absf(diff.x) < 38.0 and absf(diff.y) < 42.0:
				if player_ref.has_method("take_damage"):
					player_ref.call("take_damage", 8)
				attack_cooldown = 0.95
			elif absf(diff.x) < 520.0 and absf(diff.y) < 230.0:
				# A short, visible aim tell gives the player a fair reaction window.
				aim_time = 0.22 if combat_role == "skirmisher" else 0.30
				attack_cooldown = 1.45 if combat_role == "rifle" else 1.2
	move_and_slide()
	queue_redraw()

func _try_dodge_incoming_shot() -> void:
	if dodge_cooldown > 0.0 or not is_on_floor() or not is_instance_valid(player_ref):
		return
	for shot in get_tree().get_nodes_in_group("projectiles"):
		if not is_instance_valid(shot) or str(shot.get("faction")) != "player":
			continue
		var shot_id: int = shot.get_instance_id()
		if considered_projectile_ids.has(shot_id):
			continue
		var shot_direction: Vector2 = shot.get("direction")
		var shot_position: Vector2 = shot.global_position
		var enemy_target: Vector2 = global_position + Vector2(0.0, -23.0)
		var along: float = (enemy_target - shot_position).dot(shot_direction)
		if along < 0.0 or along > 280.0:
			continue
		var closest_point: Vector2 = shot_position + shot_direction * along
		if closest_point.distance_to(enemy_target) > 27.0:
			continue
		# Roll once for each threatening bullet. Without this memory, rolling every physics frame
		# made even low-skill enemies almost guaranteed to dodge a single shot.
		considered_projectile_ids[shot_id] = true
		if randf() > dodge_skill:
			continue

		# Different foes choose different responses. Ducking defeats shoulder-height fire;
		# jumping or sidestepping handles shots aimed lower or at an already-crouched foe.
		if combat_role == "skirmisher" and randf() < 0.60:
			evade_mode = "jump"
			velocity.y = -340.0
			velocity.x = -float(direction) * move_speed * 1.05
			_set_standing_shape()
			_set_dodge_visual(0.23)
		elif combat_role == "raider" or randf() < 0.22:
			evade_mode = "sidestep"
			evade_direction = -1.0 if player_ref.global_position.x > global_position.x else 1.0
			velocity.x = evade_direction * move_speed * 3.0
			_set_standing_shape()
			_set_dodge_visual(0.24)
		else:
			evade_mode = "duck"
			_set_crouch_shape()
			_set_dodge_visual(0.32)
		dodge_cooldown = 0.68 + randf() * 0.22
		return

func _set_dodge_visual(duration: float) -> void:
	evade_time = duration
	attack_flash_time = 0.0
	queue_redraw()

func _set_crouch_shape() -> void:
	if hit_shape == null:
		return
	hit_shape.shape = _crouch_shape
	hit_shape.position = Vector2(0.0, -9.0)

func _set_standing_shape() -> void:
	if hit_shape == null or _standing_shape == null:
		return
	hit_shape.shape = _standing_shape
	hit_shape.position = Vector2(0.0, -19.0)

func _restore_standing_shape() -> void:
	_set_standing_shape()

func _fire_at_player() -> void:
	if not is_instance_valid(player_ref):
		return
	attack_flash_time = 0.12
	var origin: Vector2 = global_position + Vector2(16.0 * float(direction), -28.0)
	var target: Vector2 = player_ref.global_position + Vector2(0.0, -25.0)
	var shot_direction: Vector2 = (target - origin).normalized()
	var shot_color: Color = Color("#ff725f") if enemy_style != "drone" else Color("#ffce69")
	var scene_root := get_tree().current_scene
	if scene_root != null and scene_root.has_method("spawn_projectile"):
		scene_root.call("spawn_projectile", origin, shot_direction, 540.0, 6, "enemy", self, shot_color)

func take_damage(amount: int) -> void:
	if defeated_flag:
		return
	health = maxi(0, health - amount)
	hit_flash_time = 0.12
	if health <= 0:
		defeated_flag = true
		defeated.emit(global_position)
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var body_color: Color = Color("#7138a3")
	var shade_color: Color = Color("#3c245e")
	var glow_color: Color = Color("#68f1d1")
	match enemy_style:
		"drone":
			body_color = Color("#526c86")
			shade_color = Color("#27384e")
			glow_color = Color("#ffcf70")
		"plant":
			body_color = Color("#58753f")
			shade_color = Color("#273d34")
			glow_color = Color("#dba4ff")
		"human":
			body_color = Color("#98513e")
			shade_color = Color("#392b32")
			glow_color = Color("#f2ce82")
	if hit_flash_time > 0.0:
		body_color = Color("#f7eee4")
	var crouched: bool = evade_mode == "duck"
	var head_y: float = -31.0 if crouched else -43.0
	var torso_y: float = -26.0 if crouched else -32.0
	draw_rect(Rect2(-13, torso_y, 26, 22), shade_color, true)
	draw_rect(Rect2(-9, head_y, 18, 14), body_color, true)
	draw_rect(Rect2(-7, head_y + 4, 4, 3), glow_color, true)
	draw_rect(Rect2(3, head_y + 4, 4, 3), glow_color, true)
	draw_rect(Rect2(-15, torso_y + 4, 5, 14), shade_color, true)
	draw_rect(Rect2(10, torso_y + 4, 5, 14), shade_color, true)
	draw_rect(Rect2(-9, -12, 7, 11), body_color, true)
	draw_rect(Rect2(3, -12, 7, 11), body_color, true)
	draw_rect(Rect2(-10, -1, 9, 3), Color("#1b2739"), true)
	draw_rect(Rect2(2, -1, 9, 3), Color("#1b2739"), true)
	var weapon_x: float = 13.0 if direction > 0 else -23.0
	draw_rect(Rect2(weapon_x, -28, 10.0, 4.0), Color("#b8d6d1"), true)
	if aim_time > 0.0 and is_instance_valid(player_ref):
		# Brief amber lead line communicates the incoming shot; it is not a damaging hitscan beam.
		var aim_vector: Vector2 = player_ref.global_position - global_position + Vector2(0.0, -25.0)
		draw_line(Vector2(14.0 * float(direction), -28), aim_vector, Color(1.0, 0.72, 0.32, 0.44), 1.0)
	if attack_flash_time > 0.0:
		draw_rect(Rect2(12.0 * float(direction) - 1.0, -30.0, 7.0, 6.0), Color("#ffe1a1"), true)
	draw_rect(Rect2(-13, -50, 26, 3), Color("#281c35"), true)
	draw_rect(Rect2(-13, -50, 26.0 * clampf(float(health) / float(max_health), 0.0, 1.0), 3), Color("#e86a73"), true)
