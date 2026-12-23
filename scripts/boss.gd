class_name SectorBoss
extends CharacterBody2D

signal defeated(world_position: Vector2)

const GRAVITY: float = 1100.0
@export var boss_name: String = "THE BREAKER"
@export var max_health: int = 280
@export var patrol_range: float = 95.0
@export var move_speed: float = 24.0
@export var contact_damage: int = 16
@export var ranged_damage: int = 12
@export var boss_style: String = "armoured"

var health: int = 280
var home_x: float = 0.0
var direction: int = -1
var facing: int = -1
var attack_state: String = "idle" # idle -> telegraph -> attack -> recovery
var attack_state_time: float = 0.8
var beam_time: float = 0.0
var hit_flash_time: float = 0.0
var defeated_flag: bool = false
var vulnerable: bool = false
var player_ref: Node2D

func _ready() -> void:
	add_to_group("enemies")
	health = max_health
	home_x = global_position.x
	player_ref = get_tree().get_first_node_in_group("player") as Node2D
	attack_state_time = 0.8

func _physics_process(delta: float) -> void:
	if defeated_flag:
		return
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	if global_position.x < home_x - patrol_range:
		direction = 1
	elif global_position.x > home_x + patrol_range:
		direction = -1
	velocity.x = float(direction) * move_speed
	beam_time = maxf(0.0, beam_time - delta)
	hit_flash_time = maxf(0.0, hit_flash_time - delta)

	if is_instance_valid(player_ref):
		var offset: Vector2 = player_ref.global_position - global_position
		if offset.x != 0.0:
			facing = int(signf(offset.x))
		if absf(offset.x) < 65.0 and absf(offset.y) < 54.0 and attack_state != "attack":
			# Contact attacks have their own short cooldown while still allowing the player to escape.
			attack_state_time -= delta
			if attack_state_time <= 0.0:
				if player_ref.has_method("take_damage"):
					player_ref.call("take_damage", contact_damage)
				attack_state_time = 0.85
		else:
			_update_attack_state(delta, offset)
	move_and_slide()
	queue_redraw()

func _update_attack_state(delta: float, offset: Vector2) -> void:
	if absf(offset.x) > 600.0 or absf(offset.y) > 105.0:
		attack_state = "idle"
		attack_state_time = 0.6
		vulnerable = false
		return
	attack_state_time -= delta
	match attack_state:
		"idle":
			if attack_state_time <= 0.0:
				attack_state = "telegraph"
				attack_state_time = 0.72
				vulnerable = false
		"telegraph":
			if attack_state_time <= 0.0:
				attack_state = "attack"
				attack_state_time = 0.16
				beam_time = 0.16
				_fire_suppression_blast()
		"attack":
			if attack_state_time <= 0.0:
				attack_state = "recovery"
				attack_state_time = 1.08
				vulnerable = true
		"recovery":
			if attack_state_time <= 0.0:
				attack_state = "idle"
				attack_state_time = 0.55
				vulnerable = false

func _fire_suppression_blast() -> void:
	if not is_instance_valid(player_ref):
		return
	var origin: Vector2 = global_position + Vector2(32.0 * float(facing), -29.0)
	var shot_direction := Vector2(float(facing), 0.0)
	var shot_color: Color = Color("#ff6b62") if boss_style != "machine" else Color("#ffca65")
	var scene_root := get_tree().current_scene
	if scene_root != null and scene_root.has_method("spawn_projectile"):
		scene_root.call("spawn_projectile", origin, shot_direction, 610.0, ranged_damage, "enemy", self, shot_color)

func take_damage(amount: int) -> void:
	if defeated_flag:
		return
	var final_amount: int = amount
	if vulnerable:
		final_amount = int(round(float(amount) * 1.35))
	health = maxi(0, health - final_amount)
	hit_flash_time = 0.12
	if health <= 0:
		defeated_flag = true
		defeated.emit(global_position)
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var armour: Color = Color("#9f563f") if hit_flash_time > 0.0 else Color("#873e47")
	var dark: Color = Color("#351f35")
	var glow: Color = Color("#ffb34d")
	if boss_style == "machine":
		armour = Color("#667f8e") if hit_flash_time <= 0.0 else Color("#f6f5e8")
		dark = Color("#263746")
		glow = Color("#73e7e0")
	elif boss_style == "organic":
		armour = Color("#6d7b45") if hit_flash_time <= 0.0 else Color("#f6f5e8")
		dark = Color("#29382d")
		glow = Color("#c19aff")
	# Vehicle-like bosses use a wide chassis silhouette; other bosses use a readable heavy-unit silhouette.
	if boss_name.contains("CRAWLER") or boss_name.contains("VEHICLE") or boss_name.contains("RIG") or boss_name.contains("TRUCK"):
		draw_rect(Rect2(-51, -49, 102, 37), dark, true)
		draw_rect(Rect2(-43, -45, 86, 25), armour, true)
		draw_rect(Rect2(-27, -64, 44, 21), dark, true)
		draw_rect(Rect2(-22, -61, 34, 13), armour, true)
		for wheel_x in [-34.0, 28.0]:
			draw_rect(Rect2(wheel_x, -16, 13, 13), dark, true)
		draw_rect(Rect2(38, -46, 24, 7), glow, true)
	else:
		draw_rect(Rect2(-31, -69, 62, 55), dark, true)
		draw_rect(Rect2(-26, -65, 52, 44), armour, true)
		draw_rect(Rect2(-21, -77, 42, 18), Color("#4b3446"), true)
		draw_rect(Rect2(-18, -72, 36, 7), glow, true)
		draw_rect(Rect2(-12, -56, 24, 12), dark, true)
		draw_rect(Rect2(-39, -51, 12, 24), dark, true)
		draw_rect(Rect2(27, -51, 12, 24), dark, true)
		draw_rect(Rect2(-25, -19, 16, 17), armour, true)
		draw_rect(Rect2(9, -19, 16, 17), armour, true)
		draw_rect(Rect2(-30, -4, 25, 5), dark, true)
		draw_rect(Rect2(6, -4, 25, 5), dark, true)
		var weapon_x: float = 27.0 if facing > 0 else -46.0
		draw_rect(Rect2(weapon_x, -48, 19.0, 8), Color("#c7d4d7"), true)
	if attack_state == "telegraph":
		draw_line(Vector2(28.0 * float(facing), -29), Vector2(520.0 * float(facing), -29), Color("#ffbf55"), 2.0)
	if beam_time > 0.0:
		# Keep the firing cue at the muzzle; the projectile itself travels visibly through the arena.
		draw_rect(Rect2(Vector2(27.0 * float(facing) - 2.0, -33.0), Vector2(12.0, 8.0)), Color("#fff0b5"), true)
	# Health bar + a visual recovery signal (small cyan marker).
	draw_rect(Rect2(-38, -91, 76, 6), Color("#241d2a"), true)
	draw_rect(Rect2(-38, -91, 76.0 * clampf(float(health) / float(max_health), 0.0, 1.0), 6), Color("#ef6464"), true)
	if vulnerable:
		draw_rect(Rect2(-5, -99, 10, 4), Color("#7ff5e4"), true)
