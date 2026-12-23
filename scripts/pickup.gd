class_name WorldPickup
extends Node2D

@export_enum("scrap", "ammo_components", "human_ammo", "wiring", "medical_materials", "power_cell", "alien_tech", "alien_ammo", "medkit", "health", "alien_gun") var pickup_type: String = "scrap"
@export var amount: int = 1
@export var display_label: String = ""
var collected: bool = false

func _ready() -> void:
	add_to_group("pickups")
	z_index = 3

func collect(player: PlayerController) -> void:
	if collected:
		return
	collected = true
	match pickup_type:
		"scrap", "ammo_components", "human_ammo", "wiring", "medical_materials", "power_cell", "alien_tech", "medkit", "health":
			player.add_resource(pickup_type, amount)
		"alien_ammo":
			player.pick_up_alien_ammo(amount)
		"alien_gun":
			player.pick_up_alien_weapon(amount)
	queue_free()

func _draw() -> void:
	var label_color: Color = _label_color_for_type()
	match pickup_type:
		"scrap":
			draw_rect(Rect2(-9, -8, 18, 15), Color("#737f8c"), true)
			draw_rect(Rect2(-6, -5, 8, 5), Color("#b4bdc4"), true)
			draw_rect(Rect2(2, 2, 4, 4), Color("#454f60"), true)
		"ammo_components", "human_ammo":
			draw_rect(Rect2(-9, -8, 18, 16), Color("#263d4e"), true)
			for i in range(3):
				draw_rect(Rect2(-6 + i * 5, -5, 3, 10), Color("#e9c56e"), true)
		"wiring":
			draw_rect(Rect2(-9, -8, 18, 16), Color("#344f62"), true)
			draw_line(Vector2(-6, -3), Vector2(6, 4), Color("#67d6e4"), 3.0)
			draw_line(Vector2(-5, 5), Vector2(5, -5), Color("#d5b965"), 2.0)
		"medical_materials", "medkit":
			draw_rect(Rect2(-9, -8, 18, 16), Color("#dce6e8"), true)
			draw_rect(Rect2(-2, -6, 4, 12), Color("#d84c58"), true)
			draw_rect(Rect2(-6, -2, 12, 4), Color("#d84c58"), true)
		"power_cell":
			draw_rect(Rect2(-7, -11, 14, 22), Color("#23384f"), true)
			draw_rect(Rect2(-4, -8, 8, 16), Color("#6debd9"), true)
		"alien_tech":
			draw_rect(Rect2(-9, -9, 18, 18), Color("#3a2859"), true)
			draw_rect(Rect2(-5, -5, 10, 10), Color("#a15fe4"), true)
			draw_rect(Rect2(-2, -2, 4, 4), Color("#7ff4de"), true)
		"alien_ammo":
			draw_rect(Rect2(-9, -7, 18, 14), Color("#3f2a66"), true)
			draw_rect(Rect2(-6, -4, 12, 8), Color("#7a45bc"), true)
			draw_rect(Rect2(-3, -2, 6, 4), Color("#88ffe1"), true)
		"health":
			draw_rect(Rect2(-8, -8, 16, 16), Color("#d84c58"), true)
			draw_rect(Rect2(-2, -6, 4, 12), Color("#f7e8e2"), true)
			draw_rect(Rect2(-6, -2, 12, 4), Color("#f7e8e2"), true)
		"alien_gun":
			draw_rect(Rect2(-13, -7, 26, 14), Color("#63369c"), true)
			draw_rect(Rect2(-8, -10, 13, 4), Color("#3e285c"), true)
			draw_rect(Rect2(3, -4, 14, 4), Color("#8fe9d6"), true)
			draw_rect(Rect2(-4, 7, 5, 7), Color("#39254f"), true)
	if not display_label.is_empty():
		draw_string(ThemeDB.fallback_font, Vector2(-26, -14), display_label, HORIZONTAL_ALIGNMENT_LEFT, 96.0, 9, label_color)

func _label_color_for_type() -> Color:
	match pickup_type:
		"scrap":
			return Color("#e1e7ed")
		"ammo_components", "human_ammo":
			return Color("#f2d98a")
		"wiring":
			return Color("#7fe6f1")
		"medical_materials", "medkit", "health":
			return Color("#ff9a9a")
		"power_cell":
			return Color("#7df6e4")
		"alien_tech", "alien_ammo", "alien_gun":
			return Color("#c8a2ff")
	return Color("#f2f5f8")
