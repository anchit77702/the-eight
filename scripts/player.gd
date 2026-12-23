class_name PlayerController
extends CharacterBody2D

signal interact_requested

const GRAVITY: float = 1100.0
const MAGAZINE_SIZE: int = 12
const ALIEN_MAGAZINE_SIZE: int = 8
const DEFAULT_WALK_SPEED: float = 170.0
const DEFAULT_RUN_SPEED: float = 270.0
const JUMP_SPEED: float = -430.0
const GROUND_ACCELERATION: float = 2050.0
const AIR_ACCELERATION: float = 1720.0
const GROUND_FRICTION: float = 2450.0
const AIR_FRICTION: float = 390.0
const MAX_JUMPS: int = 2
const DOUBLE_JUMP_SPEED: float = -405.0
const COYOTE_DURATION: float = 0.11
const JUMP_BUFFER_DURATION: float = 0.13

const CHARACTER_PROFILES: Dictionary = {
	"veteran": {"name": "Elias Voss / The Veteran", "atlas": "res://assets/characters/veteran_atlas.png", "walk": 170.0, "run": 270.0, "shot_damage": 20, "fire_interval": 0.18, "melee_damage": 35, "frame_counts": [6, 8, 7, 6, 6, 6, 4, 6]},
	"alex": {"name": "Alex Moreno", "atlas": "res://assets/characters/alex_atlas.png", "walk": 190.0, "run": 305.0, "shot_damage": 18, "fire_interval": 0.16, "melee_damage": 30, "frame_counts": [6, 6, 6, 6, 6, 6, 6, 6]},
	"kael": {"name": "Kael of Halewick", "atlas": "res://assets/characters/kael_atlas.png", "walk": 145.0, "run": 225.0, "shot_damage": 22, "fire_interval": 0.22, "melee_damage": 42, "frame_counts": [6, 6, 6, 6, 6, 6, 4, 6]},
	"ren": {"name": "Ren", "atlas": "res://assets/characters/ren_atlas.png", "walk": 165.0, "run": 255.0, "shot_damage": 24, "fire_interval": 0.20, "melee_damage": 32, "frame_counts": [6, 6, 6, 6, 6, 6, 6, 6]},
	"veyr": {"name": "Veyr", "atlas": "res://assets/characters/veyr_atlas.png", "walk": 175.0, "run": 275.0, "shot_damage": 21, "fire_interval": 0.19, "melee_damage": 34, "frame_counts": [6, 6, 6, 6, 6, 6, 6, 6]},
	"mira": {"name": "Mira Chen", "atlas": "res://assets/characters/mira_atlas.png", "walk": 160.0, "run": 245.0, "shot_damage": 18, "fire_interval": 0.18, "melee_damage": 31, "frame_counts": [5, 5, 5, 5, 5, 5, 5, 5]},
	"nyx": {"name": "Nyx", "atlas": "res://assets/characters/nyx_atlas.png", "walk": 185.0, "run": 295.0, "shot_damage": 19, "fire_interval": 0.17, "melee_damage": 36, "frame_counts": [6, 6, 6, 6, 6, 6, 6, 6]},
	"mara": {"name": "Mara", "atlas": "res://assets/characters/mara_atlas.png", "walk": 145.0, "run": 220.0, "shot_damage": 22, "fire_interval": 0.22, "melee_damage": 40, "frame_counts": [6, 6, 6, 6, 6, 6, 6, 6]}
}

const ANIMATION_ROWS: Dictionary = {
	"idle": 0, "walk": 1, "run": 2, "jump": 3,
	"shoot": 4, "melee": 5, "crouch": 6, "reload": 7
}

@onready var sprite: Sprite2D = $Sprite2D
@onready var hit_shape: CollisionShape2D = $CollisionShape2D
@onready var crouch_shape: CollisionShape2D = $CrouchCollisionShape2D

var character_id: String = "veteran"
var character_name: String = "Elias Voss / The Veteran"
var walk_speed: float = DEFAULT_WALK_SPEED
var run_speed: float = DEFAULT_RUN_SPEED
var shot_damage: int = 20
var fire_interval: float = 0.18
var melee_damage: int = 35
var frame_counts: Array[int] = [6, 8, 7, 6, 6, 6, 4, 6]

var facing: int = 1
var health: int = 100
var max_health: int = 100
var ammo_in_mag: int = MAGAZINE_SIZE
var reserve_ammo: int = 24
var ammo_components: int = 0
var scrap: int = 0
var wiring: int = 0
var medical_materials: int = 0
var power_cells: int = 0
var alien_tech: int = 0
var medkits: int = 1
var field_devices: int = 0
var vehicle_health: int = 100

var alien_ammo_in_mag: int = 0
var alien_reserve_ammo: int = 0
var has_alien_weapon: bool = false
var current_weapon: String = "rifle"

var fire_cooldown: float = 0.0
var melee_cooldown: float = 0.0
var melee_time: float = 0.0
var melee_hit_applied: bool = false
var reload_time: float = 0.0
var reloading: bool = false
var shoot_flash_time: float = 0.0
var shoot_animation_time: float = 0.0
var last_shot_direction: Vector2 = Vector2.RIGHT
var status_message: String = ""
var status_time: float = 0.0
var invulnerability_time: float = 0.0
var checkpoint_position: Vector2 = Vector2(120.0, 530.0)
var collision_crouched: bool = false
var coyote_time: float = 0.0
var jump_buffer_time: float = 0.0
var jumps_remaining: int = MAX_JUMPS

var current_row: int = 0
var frame_index: int = 0
var animation_clock: float = 0.0
var current_animation: String = "idle"
var mounted_mode: bool = false
var mounted_mode_type: String = "vehicle"

# One-shot keyboard flags stop reload, melee, interaction and item use repeating while a key is held.
var jump_pressed: bool = false
var reload_pressed: bool = false
var melee_pressed: bool = false
var medkit_pressed: bool = false
var device_pressed: bool = false
var interact_pressed: bool = false
var weapon_switch_pressed: bool = false
var visual_preview_pressed: bool = false
var visual_preview_index: int = 0

var visual_preview_order: Array[String] = ["veteran", "alex", "kael", "ren", "veyr", "mira", "nyx", "mara"]

func _ready() -> void:
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	configure_character(character_id)

func configure_character(new_character_id: String) -> void:
	character_id = new_character_id.to_lower()
	if not CHARACTER_PROFILES.has(character_id):
		character_id = "veteran"
	visual_preview_index = visual_preview_order.find(character_id)
	if visual_preview_index < 0:
		visual_preview_index = 0
	var profile: Dictionary = CHARACTER_PROFILES[character_id]
	character_name = str(profile["name"])
	walk_speed = float(profile["walk"])
	run_speed = float(profile["run"])
	shot_damage = int(profile["shot_damage"])
	fire_interval = float(profile["fire_interval"])
	melee_damage = int(profile["melee_damage"])
	frame_counts.clear()
	for count in profile["frame_counts"]:
		frame_counts.append(int(count))
	if is_instance_valid(sprite):
		var texture := load(str(profile["atlas"])) as Texture2D
		if texture != null:
			sprite.texture = texture
			sprite.hframes = 8
			sprite.vframes = 8
			sprite.frame_coords = Vector2i(0, 0)
			sprite.visible = not mounted_mode
		current_animation = "idle"
		current_row = 0
		frame_index = 0
		animation_clock = 0.0

func set_mounted_mode(enabled: bool, mode_type: String = "vehicle") -> void:
	mounted_mode = enabled
	mounted_mode_type = mode_type
	velocity = Vector2.ZERO
	if is_instance_valid(sprite):
		sprite.visible = not enabled
	jump_pressed = false
	jump_buffer_time = 0.0
	coyote_time = 0.0
	jumps_remaining = MAX_JUMPS
	if enabled:
		facing = 1
		collision_crouched = false
		sprite.position.y = -30.0
		hit_shape.set_deferred("disabled", false)
		crouch_shape.set_deferred("disabled", true)
		_show_status("%s mode: A/D steer or throttle, W/S change lane/altitude, mouse or J fires mounted gun" % ("FLIGHT" if mode_type == "flight" else "VEHICLE"))

func _input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	match key_event.keycode:
		KEY_SPACE, KEY_W, KEY_UP:
			jump_pressed = true
		KEY_R:
			reload_pressed = true
		KEY_F:
			melee_pressed = true
		KEY_Q:
			medkit_pressed = true
		KEY_V:
			device_pressed = true
		KEY_E:
			interact_pressed = true
		KEY_T:
			weapon_switch_pressed = true
		KEY_F7:
			visual_preview_pressed = true

func _physics_process(delta: float) -> void:
	_update_timers(delta)
	if mounted_mode:
		_process_mounted_actions(delta)
		return

	var grounded_before_move: bool = is_on_floor()
	if grounded_before_move:
		coyote_time = COYOTE_DURATION
		jumps_remaining = MAX_JUMPS
	else:
		coyote_time = maxf(0.0, coyote_time - delta)
	if jump_pressed:
		jump_pressed = false
		jump_buffer_time = JUMP_BUFFER_DURATION
	else:
		jump_buffer_time = maxf(0.0, jump_buffer_time - delta)
	if not grounded_before_move:
		velocity.y += GRAVITY * delta

	var crouching: bool = Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var moving_left: bool = Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var moving_right: bool = Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var move_dir: float = 0.0
	if moving_left:
		move_dir -= 1.0
	if moving_right:
		move_dir += 1.0

	if move_dir != 0.0:
		facing = int(signf(move_dir))
	var running: bool = Input.is_key_pressed(KEY_SHIFT)
	var speed: float = run_speed if running else walk_speed
	if crouching:
		speed *= 0.55
	var desired_velocity_x: float = move_dir * speed
	if absf(move_dir) > 0.01:
		var acceleration: float = GROUND_ACCELERATION if grounded_before_move else AIR_ACCELERATION
		velocity.x = move_toward(velocity.x, desired_velocity_x, acceleration * delta)
	else:
		var friction: float = GROUND_FRICTION if grounded_before_move else AIR_FRICTION
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
	_update_collision_shape(crouching)

	if jump_buffer_time > 0.0 and not crouching and not reloading and melee_time <= 0.0:
		if coyote_time > 0.0:
			# Ground jump (including a short coyote-time grace window).
			velocity.y = JUMP_SPEED
			jumps_remaining = MAX_JUMPS - 1
			coyote_time = 0.0
			jump_buffer_time = 0.0
		elif jumps_remaining > 0:
			# Mid-air jump: reset vertical velocity and retain air steering so it can dodge shots.
			velocity.y = DOUBLE_JUMP_SPEED
			jumps_remaining -= 1
			jump_buffer_time = 0.0
			_show_status("DOUBLE JUMP")
	# Resolve melee on the animation's impact window, not on the input frame.
	if melee_time > 0.0 and not melee_hit_applied and melee_time <= 0.16:
		_resolve_melee_hit()
	if reload_pressed:
		reload_pressed = false
		_start_reload()
	if weapon_switch_pressed:
		weapon_switch_pressed = false
		_switch_weapon()
	if visual_preview_pressed:
		visual_preview_pressed = false
		_cycle_visual_preview()
	if melee_pressed:
		melee_pressed = false
		if melee_cooldown <= 0.0 and not reloading:
			_start_melee()
	if (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_J)) and fire_cooldown <= 0.0 and not reloading and melee_time <= 0.0:
		_fire_weapon()
	if medkit_pressed:
		medkit_pressed = false
		_use_medkit()
	if device_pressed:
		device_pressed = false
		_use_field_device()
	if interact_pressed:
		interact_pressed = false
		interact_requested.emit()
	_process_reload(delta)
	move_and_slide()
	_collect_nearby_pickups()
	_update_animation(delta, crouching, running, move_dir)
	queue_redraw()

func _process_mounted_actions(delta: float) -> void:
	if reload_pressed:
		reload_pressed = false
		_start_reload()
	if weapon_switch_pressed:
		weapon_switch_pressed = false
		_switch_weapon()
	if (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_J)) and fire_cooldown <= 0.0 and not reloading:
		_fire_weapon()
	if medkit_pressed:
		medkit_pressed = false
		_use_medkit()
	if device_pressed:
		device_pressed = false
		_use_field_device()
	if interact_pressed:
		interact_pressed = false
		interact_requested.emit()
	_process_reload(delta)
	_collect_nearby_pickups()

func _update_timers(delta: float) -> void:
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	melee_cooldown = maxf(0.0, melee_cooldown - delta)
	melee_time = maxf(0.0, melee_time - delta)
	shoot_flash_time = maxf(0.0, shoot_flash_time - delta)
	shoot_animation_time = maxf(0.0, shoot_animation_time - delta)
	status_time = maxf(0.0, status_time - delta)
	invulnerability_time = maxf(0.0, invulnerability_time - delta)
	if status_time <= 0.0:
		status_message = ""

func _process_reload(delta: float) -> void:
	if reloading:
		reload_time -= delta
		if reload_time <= 0.0:
			_finish_reload()

func _update_collision_shape(crouching: bool) -> void:
	if crouching == collision_crouched:
		return
	collision_crouched = crouching
	hit_shape.set_deferred("disabled", crouching)
	crouch_shape.set_deferred("disabled", not crouching)
	sprite.position.y = -28.0 if crouching else -30.0

func _fire_weapon() -> void:
	var damage: int = shot_damage
	if current_weapon == "alien":
		if not has_alien_weapon:
			current_weapon = "rifle"
			return
		if alien_ammo_in_mag <= 0:
			_show_status("Alien magazine empty - reload only with compatible alien ammunition drops")
			fire_cooldown = 0.22
			return
		alien_ammo_in_mag -= 1
		damage = 28
		fire_cooldown = maxf(0.22, fire_interval)
	else:
		if ammo_in_mag <= 0:
			_show_status("Rifle magazine empty - press R to reload")
			fire_cooldown = 0.22
			return
		ammo_in_mag -= 1
		fire_cooldown = fire_interval

	shoot_flash_time = 0.075
	shoot_animation_time = 0.24
	# Mouse aiming permits deliberate shots into upper/lower lanes. Keyboard-only users
	# can hold I or W/Up to aim diagonally upward, or K or S/Down to aim diagonally downward.
	var using_mouse: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var mouse_target: Vector2 = get_global_mouse_position()
	if using_mouse and absf(mouse_target.x - global_position.x) > 8.0:
		facing = 1 if mouse_target.x > global_position.x else -1
	var aim_direction: Vector2 = Vector2(float(facing), 0.0)
	if using_mouse:
		var provisional_muzzle: Vector2 = global_position + Vector2(24.0 * float(facing), -30.0 if not collision_crouched else -24.0)
		var mouse_vector: Vector2 = mouse_target - provisional_muzzle
		if mouse_vector.length_squared() > 16.0:
			aim_direction = mouse_vector.normalized()
	elif Input.is_key_pressed(KEY_I) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		aim_direction = Vector2(float(facing), -0.72).normalized()
	elif Input.is_key_pressed(KEY_K) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		aim_direction = Vector2(float(facing), 0.72).normalized()
	var muzzle_y: float = -24.0 if collision_crouched else -31.0
	var muzzle: Vector2 = global_position + Vector2(24.0 * float(facing), muzzle_y) + Vector2(0.0, aim_direction.y * 5.0)
	last_shot_direction = aim_direction
	var shot_speed: float = 820.0 if current_weapon == "alien" else 1040.0
	var shot_color: Color = Color("#72f5e4") if current_weapon == "alien" else Color("#ffd16e")
	var scene_root := get_tree().current_scene
	if scene_root != null and scene_root.has_method("spawn_projectile"):
		scene_root.call("spawn_projectile", muzzle, aim_direction, shot_speed, damage, "player", self, shot_color)

	if current_weapon == "rifle" and ammo_in_mag == 0:
		_show_status("Rifle magazine empty - press R to reload")
	elif current_weapon == "alien" and alien_ammo_in_mag == 0:
		_show_status("Alien magazine empty - collect compatible alien ammunition")

func _switch_weapon() -> void:
	if reloading:
		_show_status("Finish reloading before switching weapons")
		return
	if not has_alien_weapon:
		_show_status("No alien weapon collected yet")
		return
	current_weapon = "alien" if current_weapon == "rifle" else "rifle"
	_show_status("Equipped alien carbine" if current_weapon == "alien" else "Equipped human rifle")

func pick_up_alien_weapon(ammo_amount: int) -> void:
	var first_alien_weapon: bool = not has_alien_weapon
	has_alien_weapon = true
	var incoming: int = maxi(0, ammo_amount)
	if first_alien_weapon:
		current_weapon = "alien"
		var loaded: int = mini(ALIEN_MAGAZINE_SIZE, incoming)
		alien_ammo_in_mag = loaded
		alien_reserve_ammo += incoming - loaded
	else:
		alien_reserve_ammo += incoming
	_show_status("Recovered alien carbine: %d loaded, %d reserve. Ammo stays separate from human guns." % [alien_ammo_in_mag, alien_reserve_ammo])

func pick_up_alien_ammo(amount: int) -> void:
	alien_reserve_ammo += maxi(0, amount)
	_show_status("Collected %d compatible alien rounds" % amount if has_alien_weapon else "Collected alien ammunition; find a compatible weapon")

func _start_melee() -> void:
	melee_cooldown = 0.58
	melee_time = 0.30
	melee_hit_applied = false
	_show_status("Melee attack — close the distance and face the target")
	queue_redraw()

func _resolve_melee_hit() -> void:
	melee_hit_applied = true
	var hit_count: int = 0
	for target in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(target):
			continue
		var offset: Vector2 = target.global_position - global_position
		if absf(offset.x) <= 56.0 and absf(offset.y) <= 46.0 and signf(offset.x) == float(facing):
			if target.has_method("take_damage"):
				target.call("take_damage", melee_damage)
				hit_count += 1
	_show_status("Melee hit %d target(s)" % hit_count if hit_count > 0 else "Melee missed — target was out of range or facing")
	queue_redraw()

func _start_reload() -> void:
	if reloading:
		return
	if current_weapon == "alien":
		if not has_alien_weapon:
			_show_status("No alien weapon collected")
			return
		if alien_ammo_in_mag >= ALIEN_MAGAZINE_SIZE or alien_reserve_ammo <= 0:
			if alien_reserve_ammo <= 0 and alien_ammo_in_mag < ALIEN_MAGAZINE_SIZE:
				_show_status("No alien ammunition reserve - collect alien drops")
			return
	else:
		if ammo_in_mag >= MAGAZINE_SIZE or reserve_ammo <= 0:
			if reserve_ammo <= 0 and ammo_in_mag < MAGAZINE_SIZE:
				_show_status("No human ammunition reserve - salvage components and craft at a bench")
			return
	reloading = true
	reload_time = 0.95 if character_id != "mara" else 1.1
	_show_status("Reloading %s" % ("alien carbine" if current_weapon == "alien" else "rifle"))

func _finish_reload() -> void:
	if current_weapon == "alien":
		var needed_alien: int = ALIEN_MAGAZINE_SIZE - alien_ammo_in_mag
		var loaded_alien: int = mini(needed_alien, alien_reserve_ammo)
		alien_ammo_in_mag += loaded_alien
		alien_reserve_ammo -= loaded_alien
	else:
		var needed: int = MAGAZINE_SIZE - ammo_in_mag
		var loaded: int = mini(needed, reserve_ammo)
		ammo_in_mag += loaded
		reserve_ammo -= loaded
	reloading = false
	_show_status("Reload complete")

func take_damage(amount: int) -> void:
	if invulnerability_time > 0.0:
		return
	invulnerability_time = 0.7
	if mounted_mode:
		vehicle_health = maxi(0, vehicle_health - amount)
		if vehicle_health <= 0:
			vehicle_health = 45
			global_position = checkpoint_position
			velocity = Vector2.ZERO
			_show_status("Vehicle disabled - recovered at the last safe checkpoint with a damaged replacement")
		else:
			_show_status("Vehicle hit! Integrity %d/100" % vehicle_health)
		return
	health = maxi(0, health - amount)
	_show_status("Hit! Find health supplies")
	if health <= 0:
		health = max_health
		global_position = checkpoint_position
		velocity = Vector2.ZERO
		if current_weapon == "alien":
			alien_ammo_in_mag = maxi(0, alien_ammo_in_mag - 3)
		else:
			ammo_in_mag = maxi(0, ammo_in_mag - 3)
		_show_status("Downed - recovered at the last checkpoint with an ammo penalty")

func _use_medkit() -> void:
	if medkits <= 0:
		_show_status("No medkits")
		return
	if health >= max_health:
		_show_status("Health already full")
		return
	medkits -= 1
	health = mini(max_health, health + 40)
	_show_status("Used medkit: +40 health")

func _use_field_device() -> void:
	if field_devices <= 0:
		_show_status("No field devices. Craft one at a workbench using a power cell, wiring and alien tech.")
		return
	field_devices -= 1
	var affected: int = 0
	for target in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(target):
			continue
		var offset: Vector2 = target.global_position - global_position
		if absf(offset.x) <= 170.0 and absf(offset.y) <= 110.0 and target.has_method("take_damage"):
			target.call("take_damage", 55)
			affected += 1
	_show_status("Disruptor pulse used; affected %d nearby hostiles. Devices remaining: %d" % [affected, field_devices])

func add_resource(resource_type: String, amount: int) -> void:
	var qty: int = maxi(0, amount)
	match resource_type:
		"scrap":
			scrap += qty
		"ammo_components":
			ammo_components += qty
		"wiring":
			wiring += qty
		"medical_materials":
			medical_materials += qty
		"power_cell":
			power_cells += qty
		"alien_tech":
			alien_tech += qty
		"medkit":
			medkits += qty
		"human_ammo", "ammo":
			reserve_ammo += qty
		"alien_ammo":
			pick_up_alien_ammo(qty)
		"health":
			health = mini(max_health, health + qty)
	_show_status("Collected %d %s" % [qty, resource_type.replace("_", " ")])

func craft_item(recipe: String) -> bool:
	match recipe:
		"rifle_ammo":
			if scrap < 2 or ammo_components < 1:
				_show_status("Rifle ammo recipe: 2 scrap + 1 ammo component -> 12 reserve rounds")
				return false
			scrap -= 2
			ammo_components -= 1
			reserve_ammo += 12
			_show_status("Crafted 12 human rifle rounds. Alien ammo cannot be crafted.")
			return true
		"medkit":
			if medical_materials < 2 or scrap < 1:
				_show_status("Medkit recipe: 2 medical materials + 1 scrap -> 1 medkit")
				return false
			medical_materials -= 2
			scrap -= 1
			medkits += 1
			_show_status("Crafted 1 medkit")
			return true
		"repair":
			if vehicle_health >= 100:
				_show_status("Vehicle integrity already full")
				return false
			if scrap < 2 or wiring < 1:
				_show_status("Repair recipe: 2 scrap + 1 wiring -> +35 vehicle/aircraft integrity")
				return false
			scrap -= 2
			wiring -= 1
			vehicle_health = mini(100, vehicle_health + 35)
			_show_status("Repaired vehicle/aircraft integrity to %d/100" % vehicle_health)
			return true
		"field_device":
			if power_cells < 1 or wiring < 2 or alien_tech < 1:
				_show_status("Field device recipe: 1 power cell + 2 wiring + 1 alien tech -> 1 disruptor")
				return false
			power_cells -= 1
			wiring -= 2
			alien_tech -= 1
			field_devices += 1
			_show_status("Crafted a disruptor. Press V to damage nearby hostiles; devices are limited.")
			return true
	_show_status("Unknown recipe")
	return false

func craft_ammo_at_workbench() -> void:
	craft_item("rifle_ammo")

func set_checkpoint(position: Vector2) -> void:
	checkpoint_position = position

func _collect_nearby_pickups() -> void:
	for pickup in get_tree().get_nodes_in_group("pickups"):
		if is_instance_valid(pickup) and pickup.global_position.distance_to(global_position + Vector2(0, -20)) < 34.0:
			if pickup.has_method("collect"):
				pickup.call("collect", self)

func _show_status(message: String) -> void:
	status_message = message
	status_time = 2.8

func _update_animation(delta: float, crouching: bool, running: bool, move_dir: float) -> void:
	var desired: String = "idle"
	if reloading:
		desired = "reload"
	elif melee_time > 0.0:
		desired = "melee"
	elif shoot_animation_time > 0.0:
		desired = "shoot"
	elif not is_on_floor():
		desired = "jump"
	elif crouching:
		desired = "crouch"
	elif absf(move_dir) > 0.01:
		desired = "run" if running else "walk"

	if desired != current_animation:
		current_animation = desired
		current_row = int(ANIMATION_ROWS[desired])
		frame_index = 0
		animation_clock = 0.0
	else:
		animation_clock += delta
		var frame_duration: float = 0.11
		if desired == "idle":
			frame_duration = 0.18
		elif desired == "run":
			frame_duration = 0.075
		elif desired == "shoot" or desired == "melee":
			frame_duration = 0.06
		if animation_clock >= frame_duration:
			animation_clock = 0.0
			var length: int = int(frame_counts[current_row])
			frame_index = (frame_index + 1) % maxi(1, length)
	if desired in ["jump", "shoot", "melee"]:
		frame_index = mini(frame_index, int(frame_counts[current_row]) - 1)
	sprite.frame_coords = Vector2i(frame_index, current_row)
	sprite.flip_h = facing < 0

func _cycle_visual_preview() -> void:
	visual_preview_index = (visual_preview_index + 1) % visual_preview_order.size()
	var preview_id: String = visual_preview_order[visual_preview_index]
	var profile: Dictionary = CHARACTER_PROFILES[preview_id]
	var preview_texture := load(str(profile["atlas"])) as Texture2D
	if preview_texture != null:
		sprite.texture = preview_texture
		sprite.hframes = 8
		sprite.vframes = 8
		sprite.frame_coords = Vector2i(0, current_row)
		sprite.flip_h = facing < 0
	_show_status("ART PREVIEW: %s - gameplay stats and story identity unchanged" % str(profile["name"]))

func _draw() -> void:
	if shoot_flash_time > 0.0 and not mounted_mode:
		var flash_y: float = -26.0 if collision_crouched else -33.0
		var flash_color: Color = Color("#7ff5e4") if current_weapon == "alien" else Color("#ffd16e")
		var alpha: float = clampf(shoot_flash_time / 0.075, 0.0, 1.0)
		var shot_dir: Vector2 = last_shot_direction.normalized()
		var flash_start: Vector2 = Vector2(25.0 * float(facing), flash_y)
		var flash_end: Vector2 = flash_start + shot_dir * 14.0
		draw_line(flash_start, flash_end, Color(0.04, 0.06, 0.08, alpha), 8.0)
		draw_line(flash_start + shot_dir * 2.0, flash_end, Color(flash_color.r, flash_color.g, flash_color.b, alpha), 4.0)
		draw_circle(flash_end, 3.0, Color(1.0, 1.0, 0.92, alpha))
