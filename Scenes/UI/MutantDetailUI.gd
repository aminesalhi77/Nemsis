extends CanvasLayer
class_name MutantDetailUI

const UIManagerScript = preload("res://UIManager.gd")
const CollectionArt = preload("res://Scripts/UI/CollectionCollectionArt.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")
const BLACK_KEY_SHADER_PATH: String = "res://Scripts/Shaders/BlackKeyAlpha.gdshader"
const MUTANT_SHEETS_DIR: String = "res://Assets/Mutants/Sheets"
const LevelUpVFXScript = preload("res://Scripts/Managers/LevelUpVFX.gd")

var root_control: Control
var anim_sprite: AnimatedSprite2D
var name_label: Label
var _stat_values: Array[Label] = []
var _portrait_stage: Control
var _portrait_frame_size: Vector2 = Vector2.ZERO
var rarity_label: Label
var subtitle_label: Label
var evolve_btn: Button
var _hp_value: Label
var _mana_value: Label
var detail_hp_bar: TextureProgressBar
var detail_mana_bar: TextureProgressBar
var traits_label: Label
var lore_label: Label
var level_up_btn: Button
var _current_mutant_uid: String = ""
var _black_key_mat: ShaderMaterial

func _ready() -> void:
	layer = 48
	if ResourceLoader.exists(BLACK_KEY_SHADER_PATH):
		var shd: Shader = load(BLACK_KEY_SHADER_PATH) as Shader
		if shd:
			_black_key_mat = ShaderMaterial.new()
			_black_key_mat.shader = shd
	_build_ui()
	hide_detail()

func _build_ui() -> void:
	if root_control:
		return
	root_control = Control.new()
	root_control.name = "RootControl"
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.theme = UIManagerScript.create_mobile_theme()
	root_control.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root_control)
	var background: TextureRect = CollectionArt.image(UIManagerScript.CODEX_BG_PATH)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root_control.add_child(background)
	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.015, 0.025, 0.06, 0.64)
	dimmer.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			hide_detail()
			dimmer.accept_event()
	)
	root_control.add_child(dimmer)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(center)
	var modal := PanelContainer.new()
	modal.name = "CodexModal"
	modal.add_theme_stylebox_override("panel", CollectionArt.slate(24))
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(modal)
	# Only the overflow scrolls on small/short screens; no scaled Control trees.
	var overflow := ScrollContainer.new()
	overflow.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	overflow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	modal.add_child(overflow)
	var columns := BoxContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 24)
	overflow.add_child(columns)
	var identity := VBoxContainer.new()
	identity.name = "PortraitAndIdentity"
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.size_flags_stretch_ratio = 0.78
	identity.add_theme_constant_override("separation", 10)
	columns.add_child(identity)
	var portrait := PanelContainer.new()
	portrait.add_theme_stylebox_override("panel", UIManagerScript.create_panel_stylebox(20, 20))
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	identity.add_child(portrait)
	_portrait_stage = Control.new()
	_portrait_stage.name = "PortraitStage"
	_portrait_stage.clip_contents = true
	portrait.add_child(_portrait_stage)
	anim_sprite = AnimatedSprite2D.new()
	anim_sprite.name = "AnimatedPortrait"
	anim_sprite.material = _black_key_mat
	_portrait_stage.add_child(anim_sprite)
	_portrait_stage.resized.connect(_fit_portrait)
	name_label = CollectionArt.label("", 30, Color("ffda84"), true)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	identity.add_child(name_label)
	subtitle_label = CollectionArt.label("", 16)
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	identity.add_child(subtitle_label)
	var badge_center := CenterContainer.new()
	identity.add_child(badge_center)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", CollectionArt.slate(10))
	badge_center.add_child(badge)
	rarity_label = CollectionArt.label("COMMON", 18, Color.WHITE, true)
	badge.add_child(rarity_label)

	var right := VBoxContainer.new()
	right.name = "CodexSections"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	columns.add_child(right)
	var stats: VBoxContainer = _make_section("CORE ATTRIBUTES", right)
	var gauges := HBoxContainer.new()
	gauges.add_theme_constant_override("separation", 16)
	stats.add_child(gauges)
	var gauge_titles: Array[Label] = []
	for kind in ["HEALTH CAPACITY", "SPECIAL MANA"]:
		var gauge := VBoxContainer.new()
		gauge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gauges.add_child(gauge)
		var gauge_title: Label = CollectionArt.label(kind, 13, Color("b7ccde"), true)
		gauge.add_child(gauge_title)
		gauge_titles.append(gauge_title)
		var hp: bool = kind == "HEALTH CAPACITY"
		var bar: TextureProgressBar = UIManagerScript.create_texture_progress_bar(
			UIManagerScript.UI_HP_BAR_BG_PATH if hp else UIManagerScript.UI_MANA_BAR_BG_PATH,
			UIManagerScript.UI_HP_BAR_FILL_PATH if hp else UIManagerScript.UI_MANA_BAR_FILL_PATH,
			Vector2(0, 22), 100, 100)
		gauge.add_child(bar)
		var amount: Label = CollectionArt.label("", 12, Color.WHITE, true)
		amount.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		amount.add_theme_color_override("font_outline_color", Color("101829"))
		amount.add_theme_constant_override("outline_size", 2)
		bar.add_child(amount)
		if hp:
			_hp_value = amount
			detail_hp_bar = bar
		else:
			_mana_value = amount
			detail_mana_bar = bar
	var stat_row := GridContainer.new()
	stat_row.columns = 4
	stat_row.add_theme_constant_override("h_separation", 12)
	stat_row.add_theme_constant_override("v_separation", 10)
	stats.add_child(stat_row)
	for key in ["HP", "ATK", "DEF", "SPD"]:
		var item := VBoxContainer.new()
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat_row.add_child(item)
		item.add_child(CollectionArt.image(CollectionArt.ART + "UI_Stat_%s.png" % key, Vector2(32, 32)))
		var caption: Label = CollectionArt.label(key, 12, Color("a8bed3"), true)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		item.add_child(caption)
		var value: Label = CollectionArt.label("0", 22, Color.WHITE, true)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		item.add_child(value)
		_stat_values.append(value)
	var trait_section: VBoxContainer = _make_section("COMBAT TRAIT", right)
	traits_label = CollectionArt.label("", 16, Color("99e6ad"))
	traits_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	trait_section.add_child(traits_label)
	var lore: VBoxContainer = _make_section("ARCHIVAL CODEX", right)
	var lore_panel: Control = lore.get_parent() as Control
	lore_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lore_scroll := ScrollContainer.new()
	lore_scroll.custom_minimum_size = Vector2(0, 96)
	lore_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lore_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lore.add_child(lore_scroll)
	lore_label = CollectionArt.label("", 17, Color("ced8e5"))
	lore_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lore_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore_scroll.add_child(lore_label)
	var actions := HBoxContainer.new()
	actions.name = "CodexActions"
	actions.add_theme_constant_override("separation", 8)
	right.add_child(actions)
	level_up_btn = CollectionArt.button("LEVEL UP", true)
	level_up_btn.pressed.connect(_on_detail_level_up_pressed)
	actions.add_child(level_up_btn)
	evolve_btn = CollectionArt.button("EVOLVE")
	evolve_btn.tooltip_text = "Evolution is not available; this is a goal indicator."
	actions.add_child(evolve_btn)
	var close: Button = CollectionArt.button("CLOSE")
	close.pressed.connect(hide_detail)
	actions.add_child(close)
	var relayout: Callable = func() -> void:
		var vp: Vector2 = UIResponsiveScript.viewport_size()
		var stacked: bool = vp.x < 900
		var desired := Vector2(minf(1440, vp.x * 0.88), minf(860, vp.y * 0.88))
		if stacked:
			desired = vp - Vector2(24, 24)
		var fitted: Vector2 = UIResponsiveScript.fit_panel(modal, desired, 12)
		modal.add_theme_stylebox_override("panel", CollectionArt.slate(16 if fitted.x < 400 else 24))
		columns.vertical = stacked
		var content_width: float = fitted.x - 48 - 24
		identity.custom_minimum_size.x = 0 if stacked else floorf(content_width * 0.4)
		right.custom_minimum_size.x = 0 if stacked else floorf(content_width * 0.6)
		for gauge_title in gauge_titles:
			gauge_title.add_theme_font_size_override("font_size", 12 if fitted.x < 430 else 13)
		columns.add_theme_constant_override("separation", 14 if stacked else 24)
		_portrait_stage.custom_minimum_size = Vector2(0, clampf(fitted.y * (0.34 if stacked else 0.60), 200, 540))
		stat_row.columns = 2 if fitted.x < 400 else 4
		for btn in [level_up_btn, evolve_btn, close]:
			btn.add_theme_font_size_override("font_size", 12 if fitted.x < 430 else 15)
		_fit_portrait.call_deferred()
	relayout.call()
	get_viewport().size_changed.connect(relayout)

func _fit_portrait() -> void:
	if not anim_sprite or not _portrait_stage or _portrait_frame_size == Vector2.ZERO:
		return
	var available: Vector2 = _portrait_stage.size - Vector2(20, 20)
	var fit: float = minf(available.x / _portrait_frame_size.x, available.y / _portrait_frame_size.y)
	anim_sprite.scale = Vector2.ONE * maxf(0.01, fit)
	anim_sprite.position = _portrait_stage.size * 0.5

func _make_section(title: String, parent: VBoxContainer) -> VBoxContainer:
	var section := PanelContainer.new()
	section.name = title.to_pascal_case()
	section.add_theme_stylebox_override("panel", CollectionArt.slate(12))
	parent.add_child(section)
	var body := VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	section.add_child(body)
	var heading: Label = CollectionArt.label(title, 18, Color("b8dbe9"), true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(heading)
	return body

## Rarity -> text colour, matching the palette used by the roster grid.
func _rarity_color(rarity: String) -> Color:
	match rarity:
		"Rare": return Color("47b2ff")
		"Epic": return Color("c56bff")
		"Legendary": return Color("ffae33")
		_: return Color("b8c4d8")

func show_mutant_detail(mutant_dict: Dictionary) -> void:
	_build_ui()
	_current_mutant_uid = str(mutant_dict.get("uid", ""))
	var m_name: String = str(mutant_dict.get("name", "Unknown Mutant"))
	var m_rarity: String = str(mutant_dict.get("rarity", "Common"))
	var m_lvl: int = int(mutant_dict.get("level", 1))
	var m_tier: int = int(mutant_dict.get("tier", 1))
	var m_elem: String = str(mutant_dict.get("element", "Pyro"))
	var m_fam: String = str(mutant_dict.get("family", "Pyroclast"))
	var m_trait: String = str(mutant_dict.get("trait", "Stoic"))

	var cur_hp: int = int(mutant_dict.get("hp", 200))
	name_label.text = "%s" % m_name
	if rarity_label:
		rarity_label.text = m_rarity.to_upper()
		rarity_label.add_theme_color_override("font_color", _rarity_color(m_rarity))
	if subtitle_label:
		subtitle_label.text = "Lv.%d · Tier %d · %s · %s" % [m_lvl, m_tier, m_fam, m_elem]
	var values: Array[int] = [cur_hp, int(mutant_dict.get("attack", 30)), int(mutant_dict.get("defense", 10)), int(mutant_dict.get("speed", 50))]
	for i in range(_stat_values.size()):
		_stat_values[i].text = str(values[i])
	if detail_hp_bar:
		detail_hp_bar.max_value = maxf(float(cur_hp), 1.0)
		detail_hp_bar.value = float(cur_hp)
		_hp_value.text = "%d HP" % cur_hp
		detail_hp_bar.tooltip_text = "Base health capacity: %d" % cur_hp
	if detail_mana_bar:
		detail_mana_bar.max_value = 100.0
		detail_mana_bar.value = 100.0
		_mana_value.text = "100 / 100"
		detail_mana_bar.tooltip_text = "Special mana pool: 100"

	var traits_db: Dictionary = GameManager.game_data.get("traits", {}) if GameManager else {}
	var t_desc: String = str((traits_db.get(m_trait, {}) as Dictionary).get("desc", "Combat Specialist"))
	traits_label.text = "%s — %s" % [m_trait, t_desc]
	lore_label.text = GameManager.get_mutant_lore(mutant_dict) if GameManager else ""

	if level_up_btn and GameManager:
		if m_lvl >= GameManager.MAX_MUTANT_LEVEL:
			level_up_btn.text = "MAX LEVEL"
			level_up_btn.disabled = true
		else:
			var cost: int = GameManager.get_mutant_level_up_gold_cost(m_lvl)
			level_up_btn.text = "LEVEL UP\n%d Gold" % cost
			level_up_btn.disabled = GameManager.current_gold < cost or _current_mutant_uid.is_empty()

	# Stays disabled: it shows the requirement rather than pretending to act.
	if evolve_btn and GameManager:
		var maxed: bool = m_lvl >= GameManager.MAX_MUTANT_LEVEL
		evolve_btn.disabled = true
		evolve_btn.text = "EVOLVE" if maxed else "EVOLVE\nLv.%d" % GameManager.MAX_MUTANT_LEVEL

	_bind_animated_portrait(mutant_dict)
	root_control.visible = true

func _on_detail_level_up_pressed() -> void:
	if _current_mutant_uid.is_empty() or not GameManager:
		return
	for i in range(GameManager.owned_mutants.size()):
		if str(GameManager.owned_mutants[i].get("uid", "")) == _current_mutant_uid:
			if GameManager.level_up_mutant_with_gold(i):
				if anim_sprite:
					LevelUpVFXScript.spawn_ui_burst(root_control, anim_sprite.global_position)
				show_mutant_detail(GameManager.owned_mutants[i])
			break

func _bind_animated_portrait(mutant_dict: Dictionary) -> void:
	if not anim_sprite:
		return
	var prefix: String = CharacterStats.resolve_sheet_prefix(
		str(mutant_dict.get("name", "")),
		str(mutant_dict.get("id", "")),
		str(mutant_dict.get("sheet_prefix", ""))
	)
	var path: String = "%s/%s_Idle.png" % [MUTANT_SHEETS_DIR, prefix]
	var sheet: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	if not sheet and ResourceLoader.exists("%s/MagmaGolem_Idle.png" % MUTANT_SHEETS_DIR):
		sheet = load("%s/MagmaGolem_Idle.png" % MUTANT_SHEETS_DIR) as Texture2D
	if not sheet:
		return


	var sf := SpriteFrames.new()
	sf.add_animation("idle")
	sf.set_animation_loop("idle", true)
	sf.set_animation_speed("idle", 10.0)

	# 4x2 HD Grid (4 columns x 2 rows = 8 frames of 512x512)
	var fw: float = float(sheet.get_width()) / 4.0
	var fh: float = float(sheet.get_height()) / 2.0
	var visible_region: Rect2 = CollectionArt.idle_bounds(sheet)
	_portrait_frame_size = visible_region.size
	for row in range(2):
		for col in range(4):
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(Vector2(float(col) * fw, float(row) * fh) + visible_region.position, visible_region.size)
			sf.add_frame("idle", atlas)

	anim_sprite.sprite_frames = sf
	_fit_portrait()
	anim_sprite.play("idle")

func hide_detail() -> void:
	if root_control:
		root_control.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if root_control and root_control.visible and event.is_action_pressed("ui_cancel"):
		hide_detail()
		get_viewport().set_input_as_handled()
