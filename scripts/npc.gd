class_name WorldNpc
extends Node2D

@export var npc_id: String = "alex"
@export var display_name: String = "ALEX"
# Retained so existing scene setup remains compatible with the current main.gd.
@export var body_color: Color = Color("#9c3942")
@export var accent_color: Color = Color("#e3b36d")

const CHARACTER_ATLASES: Dictionary = {
	"alex": "res://assets/characters/alex_atlas.png",
	"mira": "res://assets/characters/mira_atlas.png",
	"kael": "res://assets/characters/kael_atlas.png",
	"ren": "res://assets/characters/ren_atlas.png",
	"veyr": "res://assets/characters/veyr_atlas.png",
	"nyx": "res://assets/characters/nyx_atlas.png",
	"mara": "res://assets/characters/mara_atlas.png",
	"veteran": "res://assets/characters/veteran_atlas.png",
}
const IDLE_FRAME_COUNTS: Dictionary = {
	"alex": 6, "mira": 5, "kael": 6, "ren": 6,
	"veyr": 6, "nyx": 6, "mara": 6, "veteran": 6,
}

var character_sprite: Sprite2D
var idle_clock: float = 0.0
var idle_frame: int = 0

func _ready() -> void:
	var atlas_path: String = str(CHARACTER_ATLASES.get(npc_id.to_lower(), CHARACTER_ATLASES["alex"]))
	var atlas := load(atlas_path) as Texture2D
	if atlas == null:
		push_warning("Missing character atlas for NPC %s: %s" % [npc_id, atlas_path])
		return
	character_sprite = Sprite2D.new()
	character_sprite.name = "CharacterSprite"
	character_sprite.texture = atlas
	character_sprite.hframes = 8
	character_sprite.vframes = 8
	character_sprite.frame_coords = Vector2i(0, 0)
	character_sprite.position = Vector2(0, -30)
	character_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(character_sprite)
	queue_redraw()

func _process(delta: float) -> void:
	if character_sprite == null:
		return
	var count: int = int(IDLE_FRAME_COUNTS.get(npc_id.to_lower(), 6))
	if count <= 1:
		return
	idle_clock += delta
	if idle_clock >= 0.22:
		idle_clock = 0.0
		idle_frame = (idle_frame + 1) % count
		character_sprite.frame_coords = Vector2i(idle_frame, 0)

func _draw() -> void:
	# Ground shadow and nameplate remain separate from the character art.
	draw_rect(Rect2(-14, -2, 28, 3), Color(0.02, 0.04, 0.07, 0.68), true)
	draw_string(ThemeDB.fallback_font, Vector2(-35, -70), display_name, HORIZONTAL_ALIGNMENT_LEFT, 90.0, 12, Color("#edf2f4"))
