extends CanvasLayer
class_name VSIntroScreen

## The face-off that plays before a fight: the player's three mutants charge in
## from the left, the enemy three charge in from the right, and they meet in the
## middle with a VS slam.
##
## This uses the full-size idle art (not portraits) because the point of the beat
## is that the two teams visibly stare each other down. Sides are mirrored with
## `flip_h`, which is the same trick combat uses so the sprite art (drawn facing
## right) can face either way.

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")
const MUTANT_SHEETS_DIR: String = "res://Assets/Mutants/Sheets"

const SLIDE_TIME: float = 0.30
const CHARGE_DELAY: float = 0.06

var root_control: Control
var stage: Control
var player_side: Control
var enemy_side: Control
var vs_label: Label
var subtitle_label: Label
var _fighter_nodes: Array[Control] = []
var _side_of_node: Dictionary = {}

func _ready() -> void:
	layer = 40
	_build_layout()
	get_viewport().size_changed.connect(_layout_sides)

func _build_layout() -> void:
	if root_control:
		return

	root_control = Control.new()
	root_control.name = "RootControl"
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.theme = UIManagerScript.create_mobile_theme()
	add_child(root_control)

	var dimmer := ColorRect.new()
	dimmer.name = "DarkOverlay"
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dimmer.color = Color(0.01, 0.01, 0.04, 0.82)
	root_control.add_child(dimmer)

	# A warm floor glow so the two teams are not floating in a void.
	var glow := TextureRect.new()
	glow.name = "FloorGlow"
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	var g := Gradient.new()
	g.set_color(0, Color(0.55, 0.42, 1.0, 0.0))
	g.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	g.add_point(0.55, Color(0.42, 0.30, 0.85, 0.16))
	var gtex := GradientTexture2D.new()
	gtex.gradient = g
	gtex.width = 256
	gtex.height = 16
	gtex.fill_from = Vector2(0.0, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	glow.texture = gtex
	root_control.add_child(glow)

	stage = Control.new()
	stage.name = "Stage"
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(stage)

	player_side = _make_side("PlayerSide")
	enemy_side = _make_side("EnemySide")

	vs_label = Label.new()
	vs_label.name = "VS"
	vs_label.text = "VS"
	vs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vs_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_label.add_theme_font_size_override("font_size", 96)
	vs_label.add_theme_color_override("font_color", Color("ffd86b"))
	vs_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	vs_label.add_theme_constant_override("shadow_offset_x", 4)
	vs_label.add_theme_constant_override("shadow_offset_y", 6)
	root_control.add_child(vs_label)

	subtitle_label = Label.new()
	subtitle_label.name = "Subtitle"
	subtitle_label.text = "NEMSIS COLOSSEUM — 3v3 CLASH"
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle_label.add_theme_font_size_override("font_size", 20)
	subtitle_label.add_theme_color_override("font_color", Color("63f2ff"))
	root_control.add_child(subtitle_label)

func _make_side(side_name: String) -> Control:
	var side := Control.new()
	side.name = side_name
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(side)
	return side

# --- timing helpers -----------------------------------------------------------

func play_vs_intro(p_team: Array[CharacterStats], e_team: Array[CharacterStats], duration_sec: float = 2.0) -> void:
	_build_layout()
	_layout_sides()
	_fighter_nodes.clear()
	_side_of_node.clear()
	_populate_side(player_side, p_team, false)
	_populate_side(enemy_side, e_team, true)

	var has_boss: bool = false
	for enemy in e_team:
		if enemy and enemy.is_boss:
			has_boss = true
			break
	if subtitle_label:
		subtitle_label.text = "WARNING: OVERLORD BOSS CHALLENGER APPROACHING!" if has_boss else "NEMSIS COLOSSEUM — 3v3 CLASH"
		subtitle_label.add_theme_color_override("font_color", Color("ff5c74") if has_boss else Color("63f2ff"))

	root_control.modulate.a = 0.0
	vs_label.modulate.a = 0.0
	vs_label.pivot_offset = vs_label.size * 0.5
	vs_label.scale = Vector2(1.6, 1.6)

	var in_tw: Tween = create_tween()
	in_tw.tween_property(root_control, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await in_tw.finished

	# Teams charge in from their own edges, nearest fighter last.
	for i in range(_fighter_nodes.size()):
		var node: Control = _fighter_nodes[i]
		if node == null or not is_instance_valid(node):
			continue
		var from_left: bool = node.has_meta("from_left")
		var home: Vector2 = node.get_meta("home") as Vector2
		node.position = home + Vector2(-1.0 if from_left else 1.0, 0.0) * stage.size.x * 0.42
		node.modulate = Color(1, 1, 1, 0)
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_interval(float(i % 3) * CHARGE_DELAY)
		tw.tween_property(node, "position", home, SLIDE_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(node, "modulate", Color.WHITE, SLIDE_TIME * 0.7)

	await get_tree().create_timer(SLIDE_TIME + CHARGE_DELAY * 3.0).timeout

	# VS slams down between them.
	var vs_tw: Tween = create_tween().set_parallel(true)
	vs_tw.tween_property(vs_label, "modulate:a", 1.0, 0.12)
	vs_tw.tween_property(vs_label, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await vs_tw.finished

	var hold_time: float = maxf(0.2, duration_sec - SLIDE_TIME - 0.55)
	await get_tree().create_timer(hold_time).timeout

	var out_tw: Tween = create_tween()
	out_tw.tween_property(root_control, "modulate:a", 0.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await out_tw.finished
	queue_free()

# --- layout -------------------------------------------------------------------

func _layout_sides() -> void:
	var vp: Vector2 = UIResponsiveScript.viewport_size()
	if stage:
		stage.size = vp
	var wide: bool = UIResponsiveScript.is_wide(vp)
	# Sprite cells carry a lot of transparent padding, so the frame has to be
	# generous for the creature itself to read at a glance.
	var sprite_px: float = clampf(vp.y * (0.44 if wide else 0.38), 120.0, 410.0)
	# Rows are inset from the screen edges so no fighter is half cut off, and the
	# middle gap has to be wide enough for the VS slab.
	var row_w: float = vp.x * 0.33
	var mid_gap: float = vp.x * 0.26
	var bottom: float = vp.y * 0.90

	for pair in [[player_side, false], [enemy_side, true]]:
		var side: Control = pair[0]
		var is_enemy: bool = pair[1]
		if side == null:
			continue
		side.size = Vector2(row_w, sprite_px)
		side.position = Vector2(
			(vp.x - mid_gap) * 0.5 - row_w if not is_enemy else (vp.x + mid_gap) * 0.5,
			bottom - sprite_px
		)
		side.position.x = clampf(side.position.x, vp.x * 0.02, vp.x * 0.98 - row_w)
		side.set_meta("sprite_px", sprite_px)

	if vs_label:
		vs_label.add_theme_font_size_override("font_size", 56 if vp.x < 560.0 or vp.y < 440.0 else 96)
		vs_label.size = Vector2(vp.x * 0.22, vp.y * 0.24)
		vs_label.position = Vector2(vp.x * 0.39, vp.y * 0.44)
	if subtitle_label:
		subtitle_label.add_theme_font_size_override("font_size", 14 if vp.x < 560.0 else 20)
		subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		subtitle_label.size = Vector2(vp.x * 0.92, 44.0)
		subtitle_label.position = Vector2(vp.x * 0.04, vp.y * 0.28)

func _populate_side(container: Control, team: Array[CharacterStats], flip_x: bool) -> void:
	if container == null:
		return
	for child in container.get_children():
		child.queue_free()

	var side_nodes: Array[Control] = []
	var shown: Array[CharacterStats] = []
	for fighter in team:
		if fighter:
			shown.append(fighter)
	if shown.is_empty():
		return

	var sprite_px: float = float(container.get_meta("sprite_px", 150.0))
	var count: int = shown.size()
	var step: float = container.size.x / float(maxi(1, count))

	# Later fighters sit further back and stand lower, like a wedge.
	for i in range(count):
		var fighter: CharacterStats = shown[i]
		var depth: float = float(i) / float(maxi(1, count))
		var size_px: float = sprite_px * (1.0 - depth * 0.18)
		var slot_x: float = step * (float(i) + 0.5)

		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.size = Vector2(size_px, size_px)
		holder.position = Vector2(slot_x - size_px * 0.5, sprite_px - size_px - depth * 6.0)

		var tex_rect := TextureRect.new()
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex_rect.size = Vector2(size_px, size_px)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.flip_h = flip_x
		var sheet: Texture2D = _resolve_sheet(fighter)
		if sheet:
			# 4x2 HD grid: frame 2 of the idle row is the most open, readable pose.
			var fw: float = float(sheet.get_width()) / 4.0
			var fh: float = float(sheet.get_height()) / 2.0
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(fw * 2.0, 0.0, fw, fh)
			tex_rect.texture = atlas
		holder.add_child(tex_rect)

		# Name sits BELOW the art, never across its feet.
		var name_px: float = clampf(size_px * 0.075, 11.0, 15.0)
		var name_w: float = maxf(size_px, step * 0.98)
		var lbl := Label.new()
		lbl.text = fighter.character_name
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.size = Vector2(name_w, name_px + 8.0)
		lbl.position = Vector2((size_px - name_w) * 0.5, size_px - name_px * 0.4)
		lbl.clip_text = false
		lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", int(name_px))
		lbl.add_theme_color_override("font_color", Color("ff8b8b") if fighter.is_boss else Color("f7f2e4"))
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1.0))
		lbl.add_theme_constant_override("shadow_offset_x", 2)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
		lbl.add_theme_constant_override("outline_size", 4)
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.05, 0.9))
		holder.add_child(lbl)

		container.add_child(holder)
		holder.set_meta("home", holder.position)
		holder.set_meta("from_left", not flip_x)
		side_nodes.append(holder)

	# Charge order: front rank first, so the teams rush each other from the wings
	# and the back rank arrives a beat later.
	for i in range(side_nodes.size()):
		_fighter_nodes.append(side_nodes[i])

func _resolve_sheet(fighter: CharacterStats) -> Texture2D:
	var prefix: String = CharacterStats.resolve_sheet_prefix(
		fighter.character_name,
		fighter.mutant_id,
		fighter.sheet_prefix,
		fighter.element
	)
	var p: String = "%s/%s_Idle.png" % [MUTANT_SHEETS_DIR, prefix]
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	var fallback_p: String = "%s/MagmaGolem_Idle.png" % MUTANT_SHEETS_DIR
	if ResourceLoader.exists(fallback_p):
		return load(fallback_p) as Texture2D
	return null
