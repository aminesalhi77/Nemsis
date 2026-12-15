extends Control
## Visual-only reveal, intentionally isolated from gameplay. The caller must
## pass the already-selected offspring and only show after a successful claim.
## Opening, skipping and closing this screen never mutate or grant anything.
signal dismissed()
const ShopDataScript = preload("res://Scripts/UI/ShopData.gd")
const VisualRegistry = preload("res://Scripts/Mutants/MutantVisuals.gd")
const GeneArt = preload("res://Scripts/World/HabitatGeneLight.gd")
const RevealFX = preload("res://Scripts/UI/BreederRevealFX.gd")
const GENES := ["Pyro", "Terra", "Aqua", "Mecha", "Aether", "Umbra", "Prism"]
const SETTLE_AT := 3.4
const LARVA_AT := 5.0
const MUTANT_AT := 7.2
const CYCLE_INTERVAL := 0.16

var _visual_rng := RandomNumberGenerator.new()
var _parent_pool: Array[String] = []
var _outcome: Dictionary = {}
var _result_genes: Array[String] = []
var _configured := false
var _is_new := false
var _elapsed := 0.0
var _last_tick := -1
var _stage := -1
var _closed := false
var _heading: Label
var _rarity_label: Label
var _new_label: Label
var _explanation: Label
var _gene_row: HBoxContainer
var _pictures: HBoxContainer
var _larva: TextureRect
var _mutant: TextureRect
var _larva_label: Label
var _mutant_label: Label
var _action: Button
var _fx: Variant

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh(true)

## Copy immutable presentation inputs; validation errors leave the preview
## inactive. The resulting genes come from the outcome, never a visual reroll.
func configure(first: Dictionary, second: Dictionary, outcome: Dictionary, is_new: bool = false) -> bool:
	var genes_a: Variant = first.get("genes")
	var genes_b: Variant = second.get("genes")
	var result: Variant = outcome.get("genes")
	if not genes_a is Array or not genes_b is Array or not result is Array or genes_a.is_empty() or genes_b.is_empty() or result.is_empty():
		return false
	if not outcome.get("id") is String or str(outcome.get("id", "")).is_empty():
		return false
	var pool: Array[String] = []
	for gene in genes_a + genes_b:
		if not gene is String or gene not in GENES:
			return false
		if gene not in pool:
			pool.append(gene)
	var actual: Array[String] = []
	for gene in result:
		if not gene is String or gene not in GENES:
			return false
		if gene not in actual:
			actual.append(gene)
	if actual.is_empty() or actual.size() > 4:
		return false
	_visual_rng.randomize() # Presentation only; never used to choose an outcome.
	_parent_pool = pool
	_result_genes = actual
	_outcome = outcome.duplicate(true)
	_is_new = is_new
	_configured = true
	_elapsed = 0.0
	_stage = -1
	_last_tick = -1
	_closed = false
	if is_node_ready():
		_refresh(true)
	return true

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.008, 0.025, 0.027, 0.98)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_fx = RevealFX.new()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fx)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 16)
	add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	margin.add_child(stack)
	_heading = Label.new()
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.add_theme_color_override("font_color", Color("b8ff92"))
	_heading.add_theme_font_size_override("font_size", 26)
	stack.add_child(_heading)
	_new_label = Label.new()
	_new_label.text = "NEW MUTANT"
	_new_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_new_label.add_theme_font_size_override("font_size", 28)
	stack.add_child(_new_label)
	_rarity_label = Label.new()
	_rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rarity_label.add_theme_font_size_override("font_size", 24)
	stack.add_child(_rarity_label)
	_explanation = Label.new()
	_explanation.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_explanation)
	_gene_row = HBoxContainer.new()
	_gene_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_gene_row.add_theme_constant_override("separation", 12)
	stack.add_child(_gene_row)
	_pictures = HBoxContainer.new()
	_pictures.alignment = BoxContainer.ALIGNMENT_CENTER
	_pictures.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_pictures)
	var larva_column := VBoxContainer.new()
	larva_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pictures.add_child(larva_column)
	_larva = TextureRect.new()
	_larva.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_larva.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_larva.custom_minimum_size = Vector2(0, 120)
	_larva.size_flags_vertical = Control.SIZE_EXPAND_FILL
	larva_column.add_child(_larva)
	_larva_label = Label.new()
	_larva_label.text = "LARVA"
	_larva_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	larva_column.add_child(_larva_label)
	var mutant_column := VBoxContainer.new()
	mutant_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pictures.add_child(mutant_column)
	_mutant = TextureRect.new()
	_mutant.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mutant.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mutant.custom_minimum_size = Vector2(0, 120)
	_mutant.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mutant_column.add_child(_mutant)
	_mutant_label = Label.new()
	_mutant_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mutant_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mutant_column.add_child(_mutant_label)
	_action = Button.new()
	_action.custom_minimum_size = Vector2(0, 48)
	_action.pressed.connect(_on_action)
	stack.add_child(_action)

func _process(delta: float) -> void:
	if not _configured or _closed or not is_visible_in_tree():
		return
	_elapsed += maxf(0.0, delta)
	_refresh(false)

func _on_action() -> void:
	if not _configured or _closed:
		return
	if _elapsed < MUTANT_AT:
		_elapsed = MUTANT_AT
		_refresh(true)
	else:
		_closed = true
		dismissed.emit()

func _refresh(force: bool) -> void:
	if not _heading:
		return
	if not _configured:
		_heading.text = "BREEDING REVEAL"
		_explanation.text = "No result to display."
		_action.disabled = true
		_pictures.visible = false
		return
	var stage: int = 0 if _elapsed < SETTLE_AT else (1 if _elapsed < LARVA_AT else (2 if _elapsed < MUTANT_AT else 3))
	var tick: int = int(floor(_elapsed / CYCLE_INTERVAL)) if stage == 0 else -1
	if not force and stage == _stage and tick == _last_tick:
		return
	if stage != _stage:
		# These are presentation beats of the already-committed outcome, never
		# new rolls or a second hatch/claim. A skip only shows its final beat.
		match stage:
			0: preload("res://Scripts/UI/VFXOneShot.gd").breeding_stage(self, 1)
			2: preload("res://Scripts/UI/VFXOneShot.gd").breeding_stage(self, 6)
			3: preload("res://Scripts/UI/VFXOneShot.gd").breeding_stage(self, 8)
		if stage == 3:
			# Only committed common/rare/epic results get their matching color;
			# legendary has no matching study and keeps its existing reveal.
			var rarity: String = str(_outcome.get("rarity", ""))
			var reward_style: int = {"Common": 2, "Rare": 3, "Epic": 4}.get(rarity, -1)
			if reward_style >= 0:
				var reward_fx: Control = preload("res://Scripts/UI/VFXOneShot.gd").screen_accent(self, "progression", reward_style)
				if reward_fx and is_instance_valid(_fx):
					move_child(reward_fx, _fx.get_index() + 1)
		var accent: Node = get_node_or_null("LibraryBreedingAccent")
		if accent and is_instance_valid(_fx):
			move_child(accent, _fx.get_index() + 1) # Under labels and portraits.
	_stage = stage
	if _fx:
		_fx.set_rarity(str(_outcome.get("rarity", "Common")))
		_fx.set_beat(stage)
	_last_tick = tick
	_action.disabled = false
	_action.text = "SKIP" if stage < 3 else "DONE"
	var rarity: String = str(_outcome.get("rarity", "Common"))
	var rarity_color: Color = {"Common": Color("4ca9ff"), "Rare": Color("ff9e36"), "Epic": Color("c46cff"), "Legendary": Color("ff4545")}.get(rarity, Color.WHITE)
	_rarity_label.visible = stage >= 2
	_rarity_label.text = "%s MUTANT" % rarity.to_upper()
	_rarity_label.add_theme_color_override("font_color", rarity_color)
	_new_label.visible = stage >= 3 and _is_new
	_new_label.add_theme_color_override("font_color", rarity_color)
	_pictures.visible = stage >= 2
	_larva.visible = stage >= 2
	_larva_label.visible = stage >= 2
	_mutant.visible = stage >= 3
	_mutant_label.visible = stage >= 3
	if stage == 0:
		_heading.text = "ANALYZING PARENT GENES"
		_explanation.text = "Sequencing the two parents..."
		var spinning: Array[String] = []
		for i in range(_result_genes.size()):
			spinning.append(_parent_pool[_visual_rng.randi_range(0, _parent_pool.size() - 1)])
		_set_gene_icons(spinning)
	else:
		_heading.text = "GENES IDENTIFIED" if stage == 1 else "BREEDING COMPLETE"
		_explanation.text = "Result genes · the offspring may include genes beyond the parents' pool."
		_set_gene_icons(_result_genes)
		if stage >= 2:
			_larva.texture = _larva_texture(str(_outcome.get("id", "")))
			_larva_label.text = "LARVA" if _larva.texture else "LARVA · ART UNAVAILABLE"
		if stage >= 3:
			_mutant.texture = _portrait_texture(_outcome)
			_mutant_label.text = "%s\nMUTANT PREVIEW · HATCH LARVA TO OWN" % str(_outcome.get("name", "Unknown mutant"))

func _set_gene_icons(genes: Array[String]) -> void:
	for child in _gene_row.get_children():
		_gene_row.remove_child(child)
		child.queue_free()
	for gene in genes:
		var column := VBoxContainer.new()
		_gene_row.add_child(column)
		var icon := TextureRect.new()
		icon.texture = GeneArt.GLYPHS.get(gene)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(64, 64)
		column.add_child(icon)
		var label := Label.new()
		label.text = gene
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(label)

func _larva_texture(mutant_id: String) -> Texture2D:
	for entry in ShopDataScript.MUTANT_CARDS:
		if str(entry.get("id", "")) == mutant_id:
			var path: String = ShopDataScript.theme_art(str(entry.get("larva", "")))
			if ResourceLoader.exists(path):
				return load(path) as Texture2D
	return null

func _portrait_texture(data: Dictionary) -> Texture2D:
	var identity: String = str(data.get("id", ""))
	var prefix: String = VisualRegistry.resolve(identity, str(data.get("sheet_prefix", "")), str(data.get("name", "")))
	if prefix == "Unrigged" or not VisualRegistry.ENTRIES.has(prefix):
		return null
	var entry: Dictionary = VisualRegistry.ENTRIES[prefix]
	var path: String = VisualRegistry.ROOT + str(entry["folder"]) + str(entry["master"])
	return VisualRegistry.portrait(prefix) if ResourceLoader.exists(path) else null
