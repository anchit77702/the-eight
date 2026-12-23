extends Node2D

# Visible, animated pixel projectile. Collision is ray-tested from the previous to next
# physics position so fast rounds do not tunnel through enemies.
var direction: Vector2 = Vector2.RIGHT
var velocity: Vector2 = Vector2.ZERO
var damage: int = 10
var faction: String = "player" # player projectiles hit world + enemies; enemy hits world + player
var tint: Color = Color("#f8d477")
var shooter: Node = null
var life_remaining: float = 1.8
var impact_remaining: float = 0.0
var impacted: bool = false
var age: float = 0.0

func setup(origin: Vector2, aim_direction: Vector2, shot_speed: float, shot_damage: int, shot_faction: String, shot_owner: Node, shot_tint: Color) -> void:
	global_position = origin
	direction = aim_direction.normalized() if aim_direction.length_squared() > 0.001 else Vector2.RIGHT
	velocity = direction * shot_speed
	damage = maxi(1, shot_damage)
	faction = shot_faction
	shooter = shot_owner
	tint = shot_tint
	rotation = direction.angle()
	z_index = 20
	queue_redraw()

func _ready() -> void:
	add_to_group("projectiles")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()

func _physics_process(delta: float) -> void:
	age += delta
	if impacted:
		impact_remaining -= delta
		queue_redraw()
		if impact_remaining <= 0.0:
			queue_free()
		return
	life_remaining -= delta
	if life_remaining <= 0.0:
		queue_free()
		return

	var previous: Vector2 = global_position
	var next_position: Vector2 = previous + velocity * delta
	var query := PhysicsRayQueryParameters2D.create(previous, next_position)
	query.collision_mask = 5 if faction == "player" else 3
	query.collide_with_areas = true
	if is_instance_valid(shooter) and shooter is CollisionObject2D:
		query.exclude = [(shooter as CollisionObject2D).get_rid()]
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var target: Object = hit.get("collider")
		if target != null and target != shooter and target.has_method("take_damage"):
			target.call("take_damage", damage)
		global_position = hit.get("position", next_position)
		impacted = true
		impact_remaining = 0.10
		velocity = Vector2.ZERO
		queue_redraw()
		return

	global_position = next_position
	rotation = direction.angle()
	queue_redraw()

func _draw() -> void:
	if impacted:
		var alpha: float = clampf(impact_remaining / 0.10, 0.0, 1.0)
		var impact_color := Color(tint.r, tint.g, tint.b, alpha)
		var core := Color(1.0, 0.98, 0.82, alpha)
		for i in range(4):
			var angle: float = float(i) * PI * 0.5 + age * 9.0
			var axis := Vector2(cos(angle), sin(angle))
			draw_line(axis * 2.0, axis * (7.0 + (1.0 - alpha) * 4.0), impact_color, 2.0)
			draw_rect(Rect2(axis * 2.0 - Vector2(1, 1), Vector2(2, 2)), core, true)
		return

	# A dark outline, bright tracer, white-hot core and a short moving tail remain visible
	# against both dark and light environments, including when moving quickly.
	var pulse: float = 0.75 + 0.25 * absf(sin(age * 42.0))
	var bright := Color(minf(1.0, tint.r * 1.25), minf(1.0, tint.g * 1.25), minf(1.0, tint.b * 1.25), 1.0)
	draw_line(Vector2(-27, 0), Vector2(3, 0), Color(0.005, 0.012, 0.02, 0.98), 8.0)
	draw_line(Vector2(-24, 0), Vector2(2, 0), Color(tint.r, tint.g, tint.b, 0.88), 5.0)
	draw_rect(Rect2(-6, -3, 12, 6), bright, true)
	draw_rect(Rect2(-4, -2, 8, 4), Color(1.0, 1.0, 0.92, pulse), true)
	draw_rect(Rect2(-22, -1, 8, 2), Color(tint.r, tint.g, tint.b, 1.0), true)
	draw_rect(Rect2(1, -2, 3, 4), Color(1.0, 1.0, 1.0, pulse), true)
