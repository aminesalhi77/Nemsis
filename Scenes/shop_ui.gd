extends CanvasLayer
## Premium Empire Shop.
##
## Full-screen three-band layout, built entirely in code so it scales from a
## 16:9 phone to a tablet without hand-placed anchors:
##
##   [ top bar    ]  title plaque, gold / gem counters, close
##   [ content    ]  section header + horizontal card carousel
##   [ bottom dock]  authored gold plate with five section slots
##
## Content is a horizontal carousel: on wide screens it is a centered row of
## cards, and the chevrons page through them; on narrow screens the row becomes
## a ScrollContainer you can swipe.
##
## Cards are driven by Scripts/UI/ShopData.gd and styled by
## Scripts/UI/ShopTheme.gd, so this file owns layout and behaviour only.
##
## Public API preserved from the previous modal implementation:
##   open_shop(), close_shop(), open_inventory_tab()

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")
const ConfirmDialogScript = preload("res://Scenes/UI/ConfirmationDialog.gd")
const ShopDataScript = preload("res://Scripts/UI/ShopData.gd")
const ShopThemeScript = preload("res://Scripts/UI/ShopTheme.gd")
const RIG_SCRIPT = preload("res://Scripts/Mutants/MutantRig.gd")

const BACKDROP_PATH := "res://Assets/UI/Theme/Shop_Backdrop.png"
const DOCK_PATH := "res://Assets/UI/ShopKit/UI_Dock.png"
const CARD_SCENE = preload("res://Scenes/ShopCard.tscn")
const HabitatPurchaseRules = preload("res://Scripts/World/HabitatPurchaseRules.gd")
const BuildingPurchaseLimits = preload("res://Scripts/World/BuildingPurchaseLimits.gd")

## Authored dock geometry. Source is 2018x414 with five 213x192 slots.
const DOCK_AUTHORED := Vector2(2018.0, 414.0)
const DOCK_SLOT_CENTERS: Array[float] = [258.5, 633.0, 1008.5, 1383.0, 1760.0]
const DOCK_SLOT_CENTER_Y := 251.5
const DOCK_SLOT_SIZE := Vector2(213.0, 192.0)

const CARD_SIZE := Vector2(232.0, 404.0)
const CARD_WELL_H := 172.0
const CARD_GAP := 28.0
const DOCK_MAX_W := 1180.0

const BUILDING_COSTS: Dictionary = {
	"TownHall": 0,
	"GoldMine": 150,
	"LarvaMachine": 300, # Provisional economy tuning.
	"Breeder": 600, # Provisional station price.
	"CityPath": 0, # Provisional free decoration.
	# Provisional habitat purchase price; economy tuning can revise it later.
	"PyroHabitat": 300,
	"TerraHabitat": 300,
	"AquaHabitat": 300,
	"MechaHabitat": 300,
	"AetherHabitat": 300,
	"UmbraHabitat": 300,
	"PrismHabitat": 300,
	"GoldVault": 300,
	"Marketplace": 250,
	"ManaWell": 250,
	"Aviary": 300,
	"LavaDragonLair": 300,
	"MilitaryBarracks": 350,
	"DefenseTower": 250,
	"Blacksmith": 300,
	"DNASplicer": 600,
	"BuilderHut": 450,
	"ImperialStatue": 220,
	"CrystalFont": 380,
}

## Identity -> rig/motion assets, mirroring MutantVisuals.ENTRIES.
const MUTANT_ART: Dictionary = {
	"Rift Bellower": {
		"rig": "res://Assets/Mutants/RiftBellower/RiftBellower_Rig.json",
		"motion": "res://Assets/Mutants/RiftBellower/RiftBellower_Motion.json",
	},
	"Cheester": {
		"rig": "res://Assets/Mutants/Cheester/Cheester_Rig.json",
		"motion": "res://Assets/Mutants/Cheester/Cheester_Motion.json",
	},
	"Crystalline Sovereign": {
		"rig": "res://Assets/Mutants/CrystallineSovereign/Sovereign_Rig.json",
		"motion": "res://Assets/Mutants/CrystallineSovereign/Sovereign_Motion.json",
	},
	"Wolfskin Warden": {
		"rig": "res://Assets/Mutants/WolfskinWarden/WolfskinWarden_Rig.json",
		"motion": "res://Assets/Mutants/WolfskinWarden/WolfskinWarden_Motion.json",
	},
	"Pyro": {
		"rig": "res://Assets/Mutants/Pyro/Pyro_Rig.json",
		"motion": "res://Assets/Mutants/Pyro/Pyro_Motion.json",
	},
	"Aqua": {
		"rig": "res://Assets/Mutants/Aqua/Aqua_Rig.json",
		"motion": "res://Assets/Mutants/Aqua/Aqua_Motion.json",
	},
	"Terra": {
		"rig": "res://Assets/Mutants/Terra/Terra_Rig.json",
		"motion": "res://Assets/Mutants/Terra/Terra_Motion.json",
	},
	"Aether": {
		"rig": "res://Assets/Mutants/Aether/Aether_Rig.json",
		"motion": "res://Assets/Mutants/Aether/Aether_Motion.json",
	},
	"Umbra": {
		"rig": "res://Assets/Mutants/Umbra/Umbra_Rig.json",
		"motion": "res://Assets/Mutants/Umbra/Umbra_Motion.json",
	},
	"Mecha": {
		"rig": "res://Assets/Mutants/Mecha/Mecha_Rig.json",
		"motion": "res://Assets/Mutants/Mecha/Mecha_Motion.json",
	},
	"Prism": {
		"rig": "res://Assets/Mutants/Prism/Prism_Rig.json",
		"motion": "res://Assets/Mutants/Prism/Prism_Motion.json",
	},
	"Abyssal Diver": {
		"rig": "res://Assets/Mutants/AbyssalDiver/AbyssalDiver_Rig.json",
		"motion": "res://Assets/Mutants/AbyssalDiver/AbyssalDiver_Motion.json",
	},
	"Skeleton King": {
		"rig": "res://Assets/Mutants/SkeletonKing/SkeletonKing_Rig.json",
		"motion": "res://Assets/Mutants/SkeletonKing/SkeletonKing_Motion.json",
	},
	"Gravebound": {
		"rig": "res://Assets/Mutants/Gravebound/Gravebound_Rig.json",
		"motion": "res://Assets/Mutants/Gravebound/Gravebound_Motion.json",
	},
	"Dread Cavalier": {
		"rig": "res://Assets/Mutants/DreadCavalier/DreadCavalier_Rig.json",
		"motion": "res://Assets/Mutants/DreadCavalier/DreadCavalier_Motion.json",
	},
	"Ember Serpent": {
		"rig": "res://Assets/Mutants/EmberSerpent/EmberSerpent_Rig.json",
		"motion": "res://Assets/Mutants/EmberSerpent/EmberSerpent_Motion.json",
	},
	"Crow Reactor": {
		"rig": "res://Assets/Mutants/CrowReactor/CrowReactor_Rig.json",
		"motion": "res://Assets/Mutants/CrowReactor/CrowReactor_Motion.json",
	},
}

var _root: Control
var _backdrop: TextureRect
var _top_bar: PanelContainer
var _gold_label: Label
var _gem_label: Label
var _content: VBoxContainer
var _title_label: Label
var _blurb_label: Label
var _carousel: ScrollContainer
var _card_row: HBoxContainer
var _left_arrow: Button
var _right_arrow: Button
var _dock_plate: TextureRect
var _dock_slots: HBoxContainer

var _current_section: String = ShopDataScript.SECTION_BUILDINGS
var _section_buttons: Dictionary = {}
var _visible: bool = false
var _last_content_size := Vector2.ZERO
var _filter_bar: HBoxContainer
var _gene_filter := "All"
var _filter_buttons: Dictionary = {}
var _refresh_queued: bool = false
var _last_gold: int = 0
var _last_gems: int = 0
var _daily_overlay: Control
var _daily_title: Label
var _daily_description: Label
var _daily_status: Label
var _daily_buy: Button


func _ready() -> void:
	layer = 10
	_build_root()
	_build_backdrop()
	_build_top_bar()
	_build_content()
	_build_dock()
	_build_daily_offer()
	_last_gold = GameManager.current_gold
	_last_gems = GameManager.premium_gems
	_connect_game_signals()
	_select_section(_current_section, false)
	# The shop is a full-screen takeover and lives in the world map scene.
	# Without this it would build itself visible and cover the map on boot.
	_set_visible(false)
	get_viewport().size_changed.connect(_on_viewport_resized)


# --------------------------------------------------------------------------- build

func _build_root() -> void:
	# The veil covers the entire viewport; the interactive UI is inset from it.
	var viewport_root := Control.new()
	viewport_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(viewport_root)
	var veil := ColorRect.new()
	veil.name = "Veil"
	veil.color = Color(0, 0, 0, 0.6)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	viewport_root.add_child(veil)
	var safe := MarginContainer.new()
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right"]:
		safe.add_theme_constant_override(side, 30)
	for side in ["margin_top", "margin_bottom"]:
		safe.add_theme_constant_override(side, 16)
	viewport_root.add_child(safe)
	_root = Control.new()
	_root.name = "Root"
	_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	safe.add_child(_root)


func _build_backdrop() -> void:
	var viewport_root := _root.get_parent().get_parent() as Control
	# Keep an opaque fallback behind the hall in case the texture is unavailable.
	var fallback := ColorRect.new()
	fallback.name = "BackdropFallback"
	fallback.color = Color("160c22")
	fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport_root.add_child(fallback)
	viewport_root.move_child(fallback, 1)

	_backdrop = TextureRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(BACKDROP_PATH):
		_backdrop.texture = load(BACKDROP_PATH) as Texture2D
	viewport_root.add_child(_backdrop)
	# Layer order: veil, opaque fallback, hall, safe-area UI.
	viewport_root.move_child(_backdrop, 2)


func _build_top_bar() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.name = "TopBar"
	_top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top_bar.custom_minimum_size = Vector2(0, 78)
	_top_bar.add_theme_stylebox_override("panel", ShopThemeScript.flat_plate(
		Color(0.07, 0.03, 0.12, 0.94), ShopThemeScript.GOLD_DIM, 0))
	_root.add_child(_top_bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_top_bar.add_child(row)

	var spacer_l := Control.new()
	spacer_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer_l)

	# Centered independently of the right-hand currency controls.
	var plaque_bg := TextureRect.new()
	plaque_bg.texture = load("res://Assets/UI/ShopKit/UI_TopBar.png") as Texture2D
	plaque_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plaque_bg.stretch_mode = TextureRect.STRETCH_SCALE
	plaque_bg.set_anchors_preset(Control.PRESET_CENTER_TOP)
	plaque_bg.offset_left = -220
	plaque_bg.offset_right = 220
	plaque_bg.offset_top = 0
	plaque_bg.offset_bottom = 78
	plaque_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(plaque_bg)
	var plaque := Label.new()
	plaque.text = "EMPIRE SHOP"
	plaque.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plaque.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plaque.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plaque.add_theme_font_size_override("font_size", 26)
	plaque.add_theme_color_override("font_color", ShopThemeScript.GOLD)
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque_bg.add_child(plaque)

	var spacer_m := Control.new()
	spacer_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer_m)

	row.add_child(_make_counter("Gold", Color("ffc43c"), true))
	_gold_label = row.get_child(row.get_child_count() - 1).get_node("Amount") as Label
	row.add_child(_make_counter("Gems", Color("78e1ff"), false))
	_gem_label = row.get_child(row.get_child_count() - 1).get_node("Amount") as Label

	var close := Button.new()
	close.name = "CloseButton"
	close.text = ""
	close.custom_minimum_size = Vector2(52, 52)
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.add_theme_font_size_override("font_size", 24)
	close.add_theme_color_override("font_color", Color("ffece6"))
	var close_style := StyleBoxTexture.new()
	close_style.texture = load("res://Assets/UI/ShopKit/UI_Close.png") as Texture2D
	for state in ["normal", "hover", "pressed", "focus"]:
		close.add_theme_stylebox_override(state, close_style)
	close.pressed.connect(close_shop)
	row.add_child(close)


func _make_counter(_name: String, tint: Color, is_gold: bool) -> Control:
	var holder := Control.new()
	holder.name = "Counter"
	holder.custom_minimum_size = Vector2(150, 44)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var pill := TextureRect.new()
	pill.texture = load("res://Assets/UI/Currency/Gold_N_Counter.png" if is_gold else "res://Assets/UI/ShopKit/UI_Counter_Gem.png") as Texture2D
	pill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pill.stretch_mode = TextureRect.STRETCH_SCALE
	pill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(pill)
	var gem := TextureRect.new()
	gem.name = "Gem"
	gem.position = Vector2(0, 8)
	gem.size = Vector2(28, 28)
	gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var icon_path := "res://Assets/UI/Theme/UI_Gem_Icon.png" if not is_gold else "res://Assets/UI/Currency/Gold_N_Coin.png"
	if ResourceLoader.exists(icon_path):
		gem.texture = load(icon_path) as Texture2D
	else:
		gem.visible = false
		var dot := ColorRect.new()
		dot.color = tint
		dot.size = Vector2(22, 22)
		dot.position = Vector2(3, 11)
		holder.add_child(dot)
	gem.visible = false
	holder.add_child(gem)

	var amount := Label.new()
	amount.name = "Amount"
	amount.text = "0"
	amount.position = Vector2(36, 0)
	amount.add_theme_font_size_override("font_size", 22)
	amount.add_theme_color_override("font_color", ShopThemeScript.CREAM)
	amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	amount.size = Vector2(110, 44)
	holder.add_child(amount)
	return holder


func _build_content() -> void:
	_content = VBoxContainer.new()
	_content.name = "Content"
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.offset_left = 40
	_content.offset_right = -40
	_content.offset_top = 92
	_content.offset_bottom = -150
	_content.add_theme_constant_override("separation", 8)
	_root.add_child(_content)

	var header := VBoxContainer.new()
	header.add_theme_constant_override("separation", 0)
	_content.add_child(header)

	_title_label = Label.new()
	_title_label.name = "SectionTitle"
	_title_label.add_theme_font_size_override("font_size", 32)
	_title_label.add_theme_color_override("font_color", ShopThemeScript.CREAM)
	header.add_child(_title_label)

	_blurb_label = Label.new()
	_blurb_label.name = "SectionBlurb"
	_blurb_label.add_theme_font_size_override("font_size", 17)
	_blurb_label.add_theme_color_override("font_color", Color("cbb9e2"))
	_blurb_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_child(_blurb_label)
	var daily := Button.new()
	daily.name = "DailyOfferButton"
	daily.text = "DAILY OFFER"
	daily.custom_minimum_size = Vector2(150, 42)
	daily.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	daily.pressed.connect(_open_daily_offer)
	header.add_child(daily)

	var filter_scroll := ScrollContainer.new()
	filter_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	filter_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	filter_scroll.custom_minimum_size.y = 60
	_content.add_child(filter_scroll)
	_filter_bar = HBoxContainer.new()
	_filter_bar.name = "GeneFilter"
	_filter_bar.add_theme_constant_override("separation", 10)
	_filter_bar.custom_minimum_size.y = 54
	filter_scroll.add_child(_filter_bar)
	for gene in ["All", "Mechatron", "Prismatic", "Beastkin", "Voidspawn", "Biomech", "Elemental"]:
		var button := TextureButton.new()
		button.custom_minimum_size = Vector2(112, 58)
		button.ignore_texture_size = true
		button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		button.focus_mode = Control.FOCUS_NONE
		var icon_path: String = "res://Assets/UI/ShopKit/" + ("UI_Filter_Inactive.png" if gene == "All" else "UI_Gene_%s.png" % gene)
		button.texture_normal = load(icon_path) as Texture2D
		if gene == "All":
			button.modulate = Color("ffce5e")
		var text := Label.new()
		text.text = gene.to_upper()
		text.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		text.offset_top = -16
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.add_theme_font_size_override("font_size", 11)
		text.add_theme_color_override("font_shadow_color", Color.BLACK)
		text.add_theme_constant_override("shadow_offset_x", 1)
		text.add_theme_constant_override("shadow_offset_y", 1)
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(text)
		button.pressed.connect(func() -> void: _select_gene(gene))
		_filter_bar.add_child(button)
		_filter_buttons[gene] = button

	var stage_row := HBoxContainer.new()
	stage_row.name = "CarouselRow"
	stage_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_row.add_theme_constant_override("separation", 6)
	_content.add_child(stage_row)

	_left_arrow = _make_arrow("<", -1)
	stage_row.add_child(_left_arrow)

	_carousel = ScrollContainer.new()
	_carousel.name = "Carousel"
	_carousel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_carousel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_carousel.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_carousel.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_carousel.scroll_deadzone = 10
	stage_row.add_child(_carousel)
	_carousel.resized.connect(_resize_cards)

	_card_row = HBoxContainer.new()
	_card_row.name = "CardRow"
	_card_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_row.add_theme_constant_override("separation", int(CARD_GAP))
	_carousel.add_child(_card_row)

	_right_arrow = _make_arrow(">", 1)
	stage_row.add_child(_right_arrow)


func _make_arrow(glyph: String, direction: int) -> Button:
	var btn := Button.new()
	btn.text = glyph
	btn.custom_minimum_size = Vector2(46, 92)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", 26)
	btn.add_theme_color_override("font_color", ShopThemeScript.GOLD)
	btn.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed"]:
		btn.add_theme_stylebox_override(state, ShopThemeScript.flat_plate(
			Color(0.08, 0.03, 0.14, 0.80), ShopThemeScript.GOLD_DIM, 12))
	btn.pressed.connect(func() -> void: _page_carousel(direction))
	return btn


func _build_dock() -> void:
	var dock_holder := Control.new()
	dock_holder.name = "Dock"
	dock_holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dock_holder.custom_minimum_size = Vector2(0, 138)
	dock_holder.offset_top = -138
	_root.add_child(dock_holder)

	_dock_plate = TextureRect.new()
	_dock_plate.name = "Plate"
	_dock_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dock_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dock_plate.stretch_mode = TextureRect.STRETCH_SCALE
	_dock_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(DOCK_PATH):
		_dock_plate.texture = load(DOCK_PATH) as Texture2D
	dock_holder.add_child(_dock_plate)

	# Slots are laid out with the same proportions as the authored plate so the
	# icons always land inside the recessed squares.
	_dock_slots = HBoxContainer.new()
	_dock_slots.name = "Slots"
	_dock_slots.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dock_slots.alignment = BoxContainer.ALIGNMENT_CENTER
	_dock_slots.add_theme_constant_override("separation", 0)
	dock_holder.add_child(_dock_slots)

	for section in ShopDataScript.SECTIONS:
		var section_id: String = str(section["id"])
		var slot := Button.new()
		slot.name = section_id
		slot.focus_mode = Control.FOCUS_NONE
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot.add_theme_stylebox_override("normal", ShopThemeScript.flat_plate(
			Color(0, 0, 0, 0), Color(0, 0, 0, 0), 10))
		slot.add_theme_stylebox_override("hover", ShopThemeScript.slot_plate(false))

		var active_plate := TextureRect.new()
		active_plate.name = "ActivePlate"
		active_plate.texture = load("res://Assets/UI/ShopKit/UI_Dock_Active.png") as Texture2D
		active_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		active_plate.stretch_mode = TextureRect.STRETCH_SCALE
		active_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		active_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		active_plate.offset_top = -15
		active_plate.offset_bottom = -15
		slot.add_child(active_plate)

		var stack := VBoxContainer.new()
		stack.name = "Stack"
		stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.alignment = BoxContainer.ALIGNMENT_CENTER
		stack.add_theme_constant_override("separation", 2)
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(stack)

		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.custom_minimum_size = Vector2(0, 54)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var icon_path := "res://Assets/UI/ShopKit/" + "UI_Category_%s.png" % section_id.capitalize()
		if ResourceLoader.exists(icon_path):
			icon.texture = load(icon_path) as Texture2D
		stack.add_child(icon)

		var label := Label.new()
		label.name = "Label"
		label.text = str(section["label"])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 11)
		label.add_theme_color_override("font_color", Color("d0c2e2"))
		stack.add_child(label)

		slot.pressed.connect(func() -> void: _select_section(section_id))
		_dock_slots.add_child(slot)
		_section_buttons[section_id] = slot


## Owns one MutantRig and drives its manual-mode clock.
##
## MutantRig's AnimationPlayer runs with ANIMATION_CALLBACK_MODE_PROCESS_MANUAL,
## so nothing moves unless someone calls advance(delta) every frame. The arena
## does this in CombatSpriteAnimator._process; the shop has no such owner, so
## the preview carries its own.
class _RigPreviewDriver extends Control:
	var identity: String = ""
	var rig_path: String = ""
	var motion_path: String = ""
	var target_height: float = 44.0

	var rig: MutantRig = null
	var _scale_applied := false
	var _carousel_view: ScrollContainer
	var _rig_running := false
	var _build_failed := false

	func _ready() -> void:
		var parent := get_parent()
		while parent:
			if parent is ScrollContainer:
				_carousel_view = parent as ScrollContainer
				break
			parent = parent.get_parent()
		set_process(true)

	func _ensure_rig() -> void:
		if rig != null or _build_failed:
			return
		rig = MutantRig.new()
		rig.name = "Rig"
		rig.auto_flex = identity == "Rift Bellower"
		add_child(rig)
		if not rig.build(rig_path, motion_path):
			push_error("Shop preview could not build rig for " + identity)
			rig.queue_free()
			rig = null
			_build_failed = true
			return
		_scale_applied = false
		_apply_scale()
		rig.play("idle", true, 0.0)
		_rig_running = true

	func _process(delta: float) -> void:
		var on_screen: bool = is_visible_in_tree() and is_instance_valid(_carousel_view) and get_global_rect().intersects(_carousel_view.get_global_rect())
		if on_screen:
			_ensure_rig()
		if rig == null:
			return
		if _rig_running != on_screen:
			_rig_running = on_screen
			rig.process_mode = Node.PROCESS_MODE_INHERIT if on_screen else Node.PROCESS_MODE_DISABLED
		if not on_screen:
			return
		if not _scale_applied:
			_apply_scale()
		rig.advance(delta)

	## Scale to the art well using the rig's authored master size, the same
	## basis CombatSpriteAnimator.suggest_display_scale() uses.
	func _apply_scale() -> void:
		if rig == null or size.y <= 1.0:
			return
		var master: Vector2 = rig.master_size
		if master.y <= 1.0:
			return
		var factor: float = minf((size.y * 0.90) / master.y, (size.x * 0.90) / maxf(master.x, 1.0))
		factor = clampf(factor, 0.001, 3.0)
		rig.scale = Vector2(factor, factor)
		# Rig art is authored around the origin at the feet.
		rig.position = Vector2(size.x * 0.5, size.y - 6.0)
		_scale_applied = true

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			_scale_applied = false

	func play_motion(motion: String) -> void:
		if rig == null:
			return
		if rig.has_method("has_state") and not rig.has_state(motion):
			return
		rig.play(motion, true, 0.08)


func _connect_game_signals() -> void:
	GameManager.gold_changed.connect(_on_shop_gold_changed)
	GameManager.gems_changed.connect(_on_shop_gems_changed)
	GameManager.buildings_updated.connect(func() -> void:
		if _current_section in [ShopDataScript.SECTION_BUILDINGS, ShopDataScript.SECTION_DECOR]:
			_schedule_refresh())
	GameManager.town_hall_level_changed.connect(func(_lv: int) -> void:
		if _current_section in [ShopDataScript.SECTION_BUILDINGS, ShopDataScript.SECTION_DECOR]:
			_schedule_refresh())
	GameManager.mutants_inventory_changed.connect(func() -> void:
		if _current_section == ShopDataScript.SECTION_MUTANTS:
			_schedule_refresh())
	GameManager.inventory_changed.connect(_schedule_refresh)

func _crossed_price(before: int, after: int, price: int) -> bool:
	return (before < price) != (after < price)

func _on_shop_gold_changed(value: int) -> void:
	var old: int = _last_gold
	_last_gold = value
	if not _visible:
		return
	_refresh_counters()
	if _current_section == ShopDataScript.SECTION_BUILDINGS:
		for cost in BUILDING_COSTS.values():
			if _crossed_price(old, value, int(cost)):
				_schedule_refresh()
				return
		for cost in [300, 600, 1200]:
			if _crossed_price(old, value, cost):
				_schedule_refresh()
				return

func _on_shop_gems_changed(value: int) -> void:
	var old: int = _last_gems
	_last_gems = value
	if not _visible:
		return
	_refresh_counters()
	if _current_section == ShopDataScript.SECTION_BOOSTERS:
		for offer in ShopDataScript.BOOSTER_CARDS:
			if _crossed_price(old, value, int(offer.get("gems", 0))):
				_schedule_refresh()
				return


func _schedule_refresh() -> void:
	if _refresh_queued or not _visible:
		return
	_refresh_queued = true
	_refresh_if_open.call_deferred()


func _refresh_if_open() -> void:
	_refresh_queued = false
	if _visible:
		_refresh_cards()


# --------------------------------------------------------------------------- sections

func _select_section(section_id: String, animate: bool = true) -> void:
	_current_section = section_id
	(_filter_bar.get_parent() as Control).visible = section_id == ShopDataScript.SECTION_MUTANTS
	var data: Dictionary = _section_meta(section_id)
	_title_label.text = str(data.get("label", section_id.to_upper()))
	_blurb_label.text = str(data.get("blurb", ""))
	for sid in _section_buttons.keys():
		var slot: Button = _section_buttons[sid] as Button
		var active: bool = str(sid) == section_id
		var plate := slot.get_node("ActivePlate") as TextureRect
		plate.visible = active
		var stack := slot.get_node("Stack") as VBoxContainer
		stack.offset_top = -15.0 if active else 0.0
		stack.offset_bottom = -15.0 if active else 0.0

	_refresh_cards()
	if animate and _carousel:
		_carousel.scroll_horizontal = 0


func _select_gene(gene: String) -> void:
	_gene_filter = gene
	for key in _filter_buttons:
		var button: TextureButton = _filter_buttons[key]
		button.modulate = Color("ffce5e") if key == gene else Color.WHITE
		button.pivot_offset = button.size / 2.0
		button.scale = Vector2(1.1, 1.1) if key == gene else Vector2.ONE
	_refresh_cards()
	_carousel.scroll_horizontal = 0


func _section_meta(section_id: String) -> Dictionary:
	for section in ShopDataScript.SECTIONS:
		if str(section["id"]) == section_id:
			return {
				"label": str(section["label"]),
				"blurb": ShopDataScript.section_blurb(section_id),
			}
	return {"label": section_id.to_upper(), "blurb": ""}


# --------------------------------------------------------------------------- cards

func _clear_cards() -> void:
	for child in _card_row.get_children():
		_card_row.remove_child(child)
		child.queue_free()


func _refresh_cards() -> void:
	if _card_row == null:
		return
	_clear_cards()
	_refresh_counters()

	if not ShopDataScript.is_populated(_current_section):
		_card_row.add_child(_make_restocking_card())
		_resize_cards.call_deferred()
		_update_arrows()
		return

	match _current_section:
		ShopDataScript.SECTION_BUILDINGS:
			for entry in ShopDataScript.BUILDING_CARDS:
				if HabitatPurchaseRules.is_habitat(str(entry["scene"])):
					for level in range(1, 4):
						_card_row.add_child(_make_building_card(entry, level))
				else:
					_card_row.add_child(_make_building_card(entry))
		ShopDataScript.SECTION_MUTANTS:
			for entry in ShopDataScript.MUTANT_CARDS:
				if _gene_filter == "All" or str(entry["family"]) == _gene_filter:
					_card_row.add_child(_make_mutant_card(entry))
		ShopDataScript.SECTION_DECOR:
			_card_row.add_child(_make_city_path_card())
		ShopDataScript.SECTION_BOOSTERS:
			for entry in ShopDataScript.BOOSTER_CARDS:
				_card_row.add_child(_make_booster_card(entry))
		_:
			_card_row.add_child(_make_restocking_card())
	if _card_row.get_child_count() == 0:
		var empty := Label.new()
		empty.text = "No mutants available for this family yet."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.add_theme_font_size_override("font_size", 22)
		_card_row.add_child(empty)
	_resize_cards.call_deferred()
	_update_arrows()


func _card_shell() -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = CARD_SIZE
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	# Rectangular cards: the authored frame when it loads, otherwise a hard
	# flat plate with square corners (radius 0) — never a rounded blob.
	var frame := ShopThemeScript.card_frame(CARD_SIZE)
	if frame != null:
		card.add_theme_stylebox_override("panel", frame)
	else:
		card.add_theme_stylebox_override("panel", ShopThemeScript.flat_plate(
			Color(0.15, 0.07, 0.21, 0.96), ShopThemeScript.GOLD_DIM, 0))

	var body := VBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override("separation", 6)
	card.add_child(body)
	return card


func _card_body(card: PanelContainer) -> VBoxContainer:
	return card.get_node("Body") as VBoxContainer


func _art_frame(art_path: String, height: float, max_width: float = 0.0) -> Control:
	var well := PanelContainer.new()
	well.custom_minimum_size = Vector2(0, height)
	well.add_theme_stylebox_override("panel", ShopThemeScript.flat_plate(
		Color(0.17, 0.08, 0.25, 0.92), Color(0.67, 0.48, 0.13, 0.55), 10))
	well.clip_contents = true

	if art_path == "" or not ResourceLoader.exists(art_path):
		return well
	var tex := TextureRect.new()
	tex.texture = load(art_path) as Texture2D
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if max_width > 0.0:
		tex.custom_minimum_size = Vector2(max_width, height)
	well.add_child(tex)
	return well


func _card_title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", ShopThemeScript.CREAM)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(0, 40)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _card_subtitle(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color("b9a6d0"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _chip(text: String, tint: Color) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override("panel", ShopThemeScript.flat_plate(
		Color(0.07, 0.03, 0.11, 0.92), tint, 8))
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", tint)
	chip.add_child(label)
	return chip


func _action_button(text: String, kind: String, disabled: bool, action: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 46)
	btn.focus_mode = Control.FOCUS_NONE
	btn.disabled = disabled
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", ShopThemeScript.INK if kind != "ghost" else ShopThemeScript.MUTED)
	btn.add_theme_color_override("font_disabled_color", Color("9a90a8"))

	var box: StyleBox = null
	match kind:
		"upgrade":
			box = ShopThemeScript.button_upgrade(Vector2(CARD_SIZE.x - 40.0, 46.0))
		"ghost":
			box = ShopThemeScript.button_ghost(Vector2(CARD_SIZE.x - 40.0, 46.0))
		_:
			box = ShopThemeScript.button_primary(Vector2(CARD_SIZE.x - 40.0, 46.0), disabled)
	if box != null:
		btn.add_theme_stylebox_override("normal", box)
		btn.add_theme_stylebox_override("hover", box)
		btn.add_theme_stylebox_override("pressed", box)
		btn.add_theme_stylebox_override("disabled", box)
	else:
		var fallback := ShopThemeScript.flat_plate(
			Color(0.66, 0.50, 0.12) if kind != "ghost" else Color(0.20, 0.12, 0.28),
			ShopThemeScript.GOLD if kind != "ghost" else ShopThemeScript.GOLD_DIM, 12)
		for state in ["normal", "hover", "pressed", "disabled"]:
			btn.add_theme_stylebox_override(state, fallback)
	if not disabled:
		btn.pressed.connect(action)
	return btn


# --------------------------------------------------------------------------- building card

func _new_card(rarity: String, title: String, subtitle: String, art: String = "", show_rarity: bool = false):
	var card = CARD_SCENE.instantiate()
	card.configure(rarity, title, subtitle, art)
	if not show_rarity:
		card.rarity_label.text = title
		card.rarity_label.add_theme_font_size_override("font_size", 15)
		card.rarity_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		card.rarity_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		card.rarity_label.tooltip_text = title
		card.title_label.visible = false
	return card


func _make_city_path_card() -> Control:
	var card = _new_card("Common", "City Path", "Place tiles together to create walkways. Occupies one cell.", "res://Assets/Decor/CityPath.png")
	card.use_gold_action()
	card.slot_left.text = "1 × 1 · DECOR"
	card.slot_right.text = "FREE · PROVISIONAL"
	card.action_label.text = "PLACE PATH"
	card.action.disabled = not GameManager.has_placed_town_hall()
	card.action.pressed.connect(func() -> void: _begin_building_placement("CityPath"))
	return card


func _make_building_card(entry: Dictionary, purchase_level: int = 1) -> Control:
	var scene_name: String = str(entry["scene"])
	var th_placed: bool = GameManager.has_placed_town_hall()
	var th_level: int = GameManager.get_town_hall_level() if th_placed else 1
	var built: int = GameManager.get_shop_owned_building_count(scene_name)
	var stored: int = GameManager.get_inventory_count("building:" + scene_name)
	var is_habitat: bool = HabitatPurchaseRules.is_habitat(scene_name)
	var cost: int = HabitatPurchaseRules.price(scene_name, purchase_level) if is_habitat else int(BUILDING_COSTS.get(scene_name, 0))
	var required_th: int = GameManager.get_required_th_for_building(scene_name)
	var card_art: String = "res://Assets/UI/ShopKit/" + "Building_%s.png" % scene_name
	if is_habitat:
		card_art = ShopDataScript.building_art(str(entry["art"]).replace("_01.png", "_%02d.png" % purchase_level))
	elif scene_name in ["TownHall", "GoldMine", "GoldVault"] or not ResourceLoader.exists(card_art):
		card_art = ShopDataScript.building_art(str(entry["art"]))
	var title: String = "%s Lv.%d" % [str(entry["name"]), purchase_level] if is_habitat else str(entry["name"])
	var card = _new_card("Common", title, str(entry["blurb"]), card_art)
	card.use_gold_action()
	card.slot_left.text = "%dx%d · %d SLOTS" % [purchase_level + 2, purchase_level + 2, purchase_level + 1] if is_habitat else str(entry["size"])
	var limit: int = GameManager.get_shop_building_limit(scene_name, th_level)
	var repeatable: bool = BuildingPurchaseLimits.is_shared_or_repeatable(scene_name)
	if repeatable:
		card.slot_right.text = "%d/%d" % [built, limit]
	if built >= limit:
		if repeatable:
			card.action_label.text = "TOWN HALL LIMIT"
			card.action.disabled = true
		else:
			card.slot_right.text = "PLACED"
			card.action_label.text = "UPGRADE ON MAP"
			card.action.pressed.connect(func() -> void: _explain_upgrade(str(entry["name"])))
	elif not th_placed and scene_name != "TownHall":
		card.action_label.text = "Build Town Hall first"
		card.action.disabled = true
	elif required_th > th_level:
		card.action_label.text = "Town Hall Lv.%d" % required_th
		card.action.disabled = true
	elif stored > 0 and purchase_level == 1:
		card.slot_right.text = "IN INVENTORY"
		card.action_label.text = "PLACE OWNED"
		card.action.pressed.connect(func() -> void: _begin_building_placement(scene_name, purchase_level))
	elif cost > 0 and GameManager.current_gold < cost:
		card.action_label.text = "Need %d gold" % cost
		card.action.disabled = true
	else:
		if not repeatable:
			card.slot_right.text = "FREE" if cost == 0 else ""
		card.action_label.text = "PLACE FREE" if cost == 0 else "PLACE %d GOLD" % cost
		card.action.pressed.connect(func() -> void: _begin_building_placement(scene_name, purchase_level))
	return card


func _explain_upgrade(building_name: String) -> void:
	var benefit := "upgrades increase its capacity and footprint." if building_name.ends_with("Habitat") else "upgrades raise its output without a new purchase."
	if building_name == "Larva Machine":
		benefit = "upgrades add a chamber and increase its footprint at level two."
	ConfirmDialogScript.prompt(self,
		"Your %s is already built. Tap it in the sanctuary to upgrade it — "
		% building_name + benefit,
		func() -> void:
			close_shop())


# --------------------------------------------------------------------------- mutant card

func _make_mutant_card(entry: Dictionary) -> Control:
	var identity := str(entry["name"])
	var card = _new_card(str(entry.get("visual_rarity", entry["rarity"])), identity, str(entry["family"]), "", true)
	var rig := _make_rig_preview(identity, entry.get("accent", ShopThemeScript.GOLD))
	if rig != null:
		card.art_region.add_child(rig)
	var medallion := _make_larva_medallion(str(entry.get("larva", "")), 64.0)
	if medallion != null:
		card.art_region.add_child(medallion)
		medallion.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		# Include the plate's 16 px padding so the entire circle stays inside
		# the clipped art region, not just the larva diameter.
		medallion.offset_left = 4.0
		medallion.offset_top = -84.0
		medallion.offset_right = 84.0
		medallion.offset_bottom = -4.0
	var stored: int = GameManager.get_inventory_count("larva:" + str(entry["id"]))
	card.slot_left.text = "OWNED %d" % stored
	card.slot_right.text = "✦ %d" % ShopDataScript.larva_price(str(entry["rarity"]))
	card.set_preview_controls(func() -> void: _preview_mutant(identity, "idle"),
		func() -> void: _preview_mutant(identity, "flex"))
	card.use_gem_action()
	card.action_label.text = "BUY LARVA %d" % ShopDataScript.larva_price(str(entry["rarity"]))
	card.action.pressed.connect(func() -> void: _buy_larva(entry))
	return card


## Circular gold-ringed larva badge, the hatch identity for a mutant card.
func _make_larva_medallion(larva_file: String, diameter: float) -> Control:
	if larva_file.is_empty():
		return null
	var larva_path := ShopDataScript.theme_art(larva_file)
	if not ResourceLoader.exists(larva_path):
		return null

	var badge := Control.new()
	badge.name = "LarvaMedallion"
	badge.custom_minimum_size = Vector2(diameter + 16.0, diameter + 16.0)
	badge.size = badge.custom_minimum_size
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Outlined circular plate underneath, so the badge reads as a solid badge
	# instead of a larva sticker floating on the card.
	var plate_path := ShopThemeScript.BADGE_PLATE
	if ResourceLoader.exists(plate_path):
		var plate := TextureRect.new()
		plate.texture = load(plate_path) as Texture2D
		plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(plate)

	var larva := TextureRect.new()
	larva.texture = load(larva_path) as Texture2D
	larva.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	larva.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# Inset inside the plate's inner ring.
	var inset: float = diameter * 0.10
	larva.position = Vector2(8.0 + inset, 8.0 + inset)
	larva.size = Vector2(diameter - inset * 2.0, diameter - inset * 2.0)
	larva.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(larva)

	# Only fall back to the standalone ring when the plate could not load;
	# the plate already carries its own gold double ring, and drawing both
	# produced a misaligned halo.
	if not ResourceLoader.exists(plate_path) and ResourceLoader.exists(ShopThemeScript.RING_GOLD):
		var ring := TextureRect.new()
		ring.texture = load(ShopThemeScript.RING_GOLD) as Texture2D
		ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(ring)
	return badge


## Live animated preview of a rigged mutant.
##
## MutantRig multiplexes its AnimationPlayer in MANUAL callback mode and expects
## the owner to drive `advance(delta)` — in the arena that owner is
## CombatSpriteAnimator. The shop therefore needs its own driver node, otherwise
## the card shows a frozen first pose.
func _make_rig_preview(identity: String, _accent: Color) -> Control:
	var art: Dictionary = MUTANT_ART.get(identity, {})
	if art.is_empty():
		return null
	var rig_path: String = str(art["rig"])
	var motion_path: String = str(art["motion"])
	if not ResourceLoader.exists(rig_path) or not ResourceLoader.exists(motion_path):
		return null

	var holder := _RigPreviewDriver.new()
	holder.name = "PreviewRig"
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.identity = identity
	holder.rig_path = rig_path
	holder.motion_path = motion_path
	holder.target_height = 44.0
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return holder


func _preview_mutant(identity: String, motion: String) -> void:
	# Only the matching card restarts; the others keep breathing.
	for card in _card_row.get_children():
		var preview := card.find_child("PreviewRig", true, false)
		if preview is _RigPreviewDriver and (preview as _RigPreviewDriver).identity == identity:
			(preview as _RigPreviewDriver).play_motion(motion)


func _buy_larva(entry: Dictionary) -> void:
	var price: int = ShopDataScript.larva_price(str(entry["rarity"]))
	var mutant_id: String = str(entry["id"])
	ConfirmDialogScript.prompt(self,
		"Buy %s larva for ✦ %d gems? It will be stored until you add it to a Larva Machine." % [str(entry["name"]), price],
		func() -> void:
			var result: Dictionary = GameManager.purchase_mutant_larva(mutant_id, price)
			if not result.get("ok", false):
				_blurb_label.text = "Larva not purchased: %s. No gems were charged." % str(result.get("reason", "unavailable"))
				GameManager.purchase_failed.emit("Larva purchase failed: %s" % str(result.get("reason", "unavailable")))
			else:
				_blurb_label.text = "%s larva saved to INVENTORY → LARVAE (owned: %d)." % [str(entry.get("name", mutant_id)), GameManager.get_inventory_count("larva:" + mutant_id)]
				if not result.get("primary_written", false):
					_blurb_label.text += " Saved to backup; primary save needs attention."
			_schedule_refresh()
	)


# --------------------------------------------------------------------------- booster card

func _make_booster_card(entry: Dictionary) -> Control:
	var art_by_item := {
		"gold_booster": "Art_Booster.png",
		"gem_pouch": "Art_GemPouch.png",
		"xp_tome": "Art_Tome.png",
	}
	var art_path: String = "res://Assets/UI/ShopKit/" + str(art_by_item.get(str(entry["item"]), "Art_Booster.png"))
	var dna_info: Dictionary = preload("res://Scripts/World/BreedDnaItems.gd").item_data(str(entry["item"]))
	if not dna_info.is_empty():
		art_path = str(dna_info.icon)
	var card = _new_card("Common", str(entry["name"]), str(entry["blurb"]), art_path)
	card.use_gem_action()
	card.slot_left.text = "OWNED %d" % GameManager.get_inventory_count(str(entry["item"]))
	var price: int = int(entry["gems"])
	card.action_label.text = str(price)
	card.action.disabled = GameManager.premium_gems < price
	card.action.pressed.connect(func() -> void: _buy_booster(entry))
	return card


func _buy_booster(entry: Dictionary) -> void:
	var price: int = int(entry["gems"])
	ConfirmDialogScript.prompt(self,
		"Buy %s for ✦ %d gems? %s" % [str(entry["name"]), price, "Use it from Inventory → Breed DNA." if str(entry["item"]).begins_with("breed_dna_") else "It will be stored for future use."],
		func() -> void: _purchase_booster(entry))


func _purchase_booster(entry: Dictionary) -> void:
	var known: bool = false
	for offer in ShopDataScript.BOOSTER_CARDS:
		if str(offer["item"]) == str(entry["item"]) and int(offer["gems"]) == int(entry["gems"]):
			known = true
			break
	if not known:
		GameManager.purchase_failed.emit("This item is unavailable.")
		return
	var price: int = int(entry["gems"])
	if str(entry["item"]).begins_with("breed_dna_"):
		var result: Dictionary = GameManager.purchase_breed_dna_item(str(entry["item"]), price)
		if not result.get("ok", false):
			GameManager.purchase_failed.emit("DNA purchase failed: %s" % str(result.get("reason", "unavailable")))
		elif not result.get("primary_written", false):
			GameManager.purchase_failed.emit("Warning: primary save failed; purchase saved in backup only.")
		_schedule_refresh()
		return
	if not GameManager.spend_gems(price):
		return
	GameManager.add_inventory_item(str(entry["item"]), 1)
	_schedule_refresh()


# --------------------------------------------------------------------------- placeholders

func _make_restocking_card() -> Control:
	var art_name: String = "Art_Decor.png" if _current_section == ShopDataScript.SECTION_DECOR else "Art_Armory.png"
	var art_path: String = "res://Assets/UI/ShopKit/" + art_name
	var card = _new_card("Common", ShopDataScript.section_label(_current_section), "Restocking — new stock arrives soon.", art_path)
	card.action_label.text = "COMING SOON"
	card.action.disabled = true
	return card


# --------------------------------------------------------------------------- counters / nav

func _refresh_counters() -> void:
	if _gold_label:
		_gold_label.text = _abbreviate(GameManager.current_gold)
	if _gem_label:
		_gem_label.text = _abbreviate(GameManager.premium_gems)


func _abbreviate(value: int) -> String:
	if value >= 1_000_000:
		return "%.1fM" % (value / 1_000_000.0)
	if value >= 10_000:
		return "%.1fK" % (value / 1_000.0)
	return str(value)


func _page_carousel(direction: int) -> void:
	if _carousel == null:
		return
	var page: float = _carousel.size.x * 0.86
	_carousel.scroll_horizontal = int(clampf(
		float(_carousel.scroll_horizontal) + page * direction,
		0.0,
		maxf(0.0, float(_card_row.size.x - _carousel.size.x))))


func _update_arrows() -> void:
	if _carousel == null or _card_row == null:
		return
	var overflow: bool = _card_row.get_combined_minimum_size().x > _carousel.size.x + 4.0
	if _left_arrow:
		_left_arrow.visible = overflow
	if _right_arrow:
		_right_arrow.visible = overflow


func _resize_cards() -> void:
	if _carousel == null or _card_row == null or _carousel.size.x <= 1.0:
		return
	var width := maxf(235.0, (_carousel.size.x - CARD_GAP * 3.0) / 4.0)
	for card in _card_row.get_children():
		card.custom_minimum_size = Vector2(width, minf(width / 0.565, maxf(1.0, _carousel.size.y - 16.0)))
	_update_arrows.call_deferred()


func _on_viewport_resized() -> void:
	if _content == null:
		return
	var vp: Vector2 = UIResponsiveScript.viewport_size()
	# Phone-height screens get a tighter dock and shorter cards.
	var compact: bool = vp.y < 700.0
	var dock_h: float = 112.0 if compact else 138.0
	var dock := _root.get_node_or_null("Dock") as Control
	if dock:
		dock.custom_minimum_size = Vector2(0, dock_h)
		dock.offset_top = -dock_h
	_content.offset_bottom = -(dock_h + 12.0)
	_title_label.add_theme_font_size_override("font_size", 26 if compact else 32)
	_resize_cards.call_deferred()
	_update_arrows()


# --------------------------------------------------------------------------- public API

func open_shop() -> void:
	_refresh_counters()
	_refresh_cards()
	_set_visible(true)


func close_shop() -> void:
	if is_instance_valid(_daily_overlay):
		_daily_overlay.hide()
	_set_visible(false)


func is_open() -> bool:
	return _visible


func open_inventory_tab() -> void:
	# Keep the existing navigation entry point honest until the dedicated
	# inventory interface is implemented. Do not redirect players to a store.
	GameManager.purchase_failed.emit("The inventory interface is coming later. Your purchases are saved.")


func _set_visible(state: bool) -> void:
	_visible = state
	if _root:
		(_root.get_parent().get_parent() as Control).visible = state
	if state:
		_refresh_counters()
		# Deferred: sizes are 0 until the tree has laid out, so calling this
		# synchronously would compute the dock from a zero-height viewport.
		_on_viewport_resized.call_deferred()
		_update_arrows.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if _visible and event.is_action_pressed("ui_cancel"):
		if is_instance_valid(_daily_overlay) and _daily_overlay.visible:
			_daily_overlay.hide()
		else:
			close_shop()
		get_viewport().set_input_as_handled()


# Start a preview only. Currency or a previously stored item is consumed by
# BuildingManager after a valid placement, never while the shop is open.
func _begin_building_placement(scene_name: String, purchase_level: int = 1) -> void:
	if not BUILDING_COSTS.has(scene_name):
		GameManager.purchase_failed.emit("This building is unavailable.")
		return
	var is_habitat: bool = HabitatPurchaseRules.is_habitat(scene_name)
	if (not is_habitat and purchase_level != 1) or (is_habitat and HabitatPurchaseRules.price(scene_name, purchase_level) < 0):
		GameManager.purchase_failed.emit("This building level is unavailable.")
		return
	var path: String = "res://Scenes/Buildings/" + scene_name + ".tscn"
	if not ResourceLoader.exists(path):
		GameManager.purchase_failed.emit("This building is unavailable.")
		return
	var built: int = GameManager.get_shop_owned_building_count(scene_name)
	var limit: int = GameManager.get_shop_building_limit(scene_name)
	if built >= limit:
		GameManager.purchase_failed.emit("Building limit reached for this Town Hall level.")
		return
	if scene_name != "TownHall" and not GameManager.has_placed_town_hall():
		GameManager.purchase_failed.emit("Place your Town Hall first to unlock Sanctuary construction!")
		return
	if GameManager.get_required_th_for_building(scene_name) > GameManager.get_town_hall_level():
		GameManager.purchase_failed.emit("Your Town Hall level is too low.")
		return
	var item_id: String = "building:" + scene_name
	# Legacy stored habitats represent level 1 only, never a free higher tier.
	var stored: bool = purchase_level == 1 and GameManager.get_inventory_count(item_id) > 0
	var cost: int = HabitatPurchaseRules.price(scene_name, purchase_level) if is_habitat else int(BUILDING_COSTS[scene_name])
	if not stored and GameManager.current_gold < cost:
		GameManager.purchase_failed.emit("Not enough Gold! Need %d Gold." % cost)
		return
	var world: Node = get_parent()
	var manager: BuildingManager = world.get_node_or_null("BuildingManager") as BuildingManager if world else null
	var scene: PackedScene = load(path) as PackedScene
	if manager == null or scene == null or manager.buildings_container == null:
		GameManager.purchase_failed.emit("Building placement is unavailable.")
		return
	manager.start_placement(scene, 0, purchase_level)
	if manager.current_ghost == null:
		return
	manager.current_ghost.set_meta("purchase_scene", scene_name)
	manager.current_ghost.set_meta("purchase_level", purchase_level)
	manager.current_ghost.set_meta("purchase_cost", cost)
	manager.current_ghost.set_meta("purchase_inventory_item", item_id if stored else "")
	close_shop()


# Daily deal uses the existing model. No purchase happens when showing it.
# The VFX belongs to the overlay and never draws a fake offer card.
func _build_daily_offer() -> void:
	_daily_overlay = Control.new()
	_daily_overlay.name = "DailyOfferOverlay"
	_daily_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_daily_overlay)
	_daily_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.015, 0.04, 0.86)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_daily_overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(320, 0)
	panel.add_theme_stylebox_override("panel", ShopThemeScript.flat_plate(Color("182238"), ShopThemeScript.GOLD_DIM, 16))
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	_daily_title = Label.new()
	_daily_title.add_theme_font_size_override("font_size", 21)
	_daily_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_daily_title)
	_daily_description = Label.new()
	_daily_description.custom_minimum_size.x = 300
	_daily_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_daily_description)
	_daily_status = Label.new()
	_daily_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_daily_status)
	_daily_buy = Button.new()
	_daily_buy.custom_minimum_size.y = 48
	_daily_buy.pressed.connect(_confirm_daily_offer)
	column.add_child(_daily_buy)
	var close := Button.new()
	close.text = "CLOSE"
	close.custom_minimum_size.y = 44
	close.pressed.connect(func() -> void: _daily_overlay.hide())
	column.add_child(close)
	_daily_overlay.hide()

func _open_daily_offer() -> void:
	if not _visible or not is_instance_valid(_daily_overlay):
		return
	_daily_overlay.show()
	_refresh_daily_offer()
	var fx: Control = preload("res://Scripts/UI/VFXFutureEvents.gd").daily_offer_revealed(_daily_overlay)
	if fx:
		_daily_overlay.move_child(fx, 1) # Above shade, below the real offer.

func _refresh_daily_offer(message: String = "") -> void:
	var deal: Dictionary = GameManager.get_daily_deal()
	_daily_title.text = str(deal.get("title", "DAILY OFFER"))
	_daily_description.text = str(deal.get("desc", "Offer unavailable."))
	var purchased: bool = bool(deal.get("purchased", false))
	var remaining: int = GameManager.get_daily_deal_seconds_remaining()
	_daily_status.text = message if not message.is_empty() else ("Already purchased today." if purchased else "Refreshes in %s" % Building.format_seconds(remaining))
	_daily_buy.disabled = purchased or deal.is_empty()
	_daily_buy.text = "PURCHASED" if purchased else "BUY FOR %d GEMS" % int(deal.get("gem_cost", 0))

func _confirm_daily_offer() -> void:
	var expected: Dictionary = GameManager.get_daily_deal().duplicate(true)
	if expected.is_empty() or bool(expected.get("purchased", false)):
		_refresh_daily_offer()
		return
	ConfirmDialogScript.prompt(self, "Buy this daily offer for %d gems?" % int(expected.get("gem_cost", 0)), func() -> void:
		if not _visible or not is_instance_valid(_daily_overlay) or not _daily_overlay.visible:
			return
		var current: Dictionary = GameManager.get_daily_deal()
		for key: String in ["type", "scene", "mutant_id", "gem_cost", "expires_unix", "purchased"]:
			if current.get(key) != expected.get(key):
				_refresh_daily_offer("Offer changed. Review it before buying.")
				return
		var result: Dictionary = GameManager.purchase_daily_deal()
		if result.get("ok", false):
			var note := "Saved to inventory."
			if not result.get("primary_written", false):
				note += " Saved to backup; primary save needs attention."
			_refresh_daily_offer(note)
		else:
			_refresh_daily_offer("Not purchased: %s." % str(result.get("reason", "unavailable")))
	)
