extends Node

## Player-facing preferences that are not audio (AudioManager owns those).
##
## Everything lives in the same `user://settings.cfg` file AudioManager writes,
## under a `[gameplay]` / `[display]` / `[graphics]` section, so a single file
## holds all of a player's settings. Values are read defensively: a missing or
## corrupt entry falls back to the default instead of erroring.

const SETTINGS_CFG_PATH: String = "user://settings.cfg"

signal changed

const DEFAULTS: Dictionary = {
	"gameplay/combat_speed": 1.0,     # 0.75 / 1.0 / 1.25 / 1.5
	"gameplay/auto_battle": false,    # let the AI run player turns
	"gameplay/screen_shake": true,
	"graphics/show_damage_numbers": true,
	"graphics/menu_fx": true,         # key art pan/shimmer embers on the menu
	"display/fullscreen": false,
	"display/vsync": true,
}

var combat_speed: float = 1.0
var auto_battle: bool = false
var screen_shake: bool = true
var show_damage_numbers: bool = true
var menu_fx: bool = true
var fullscreen: bool = false
var vsync: bool = true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_display_settings()

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_CFG_PATH) != OK:
		return
	combat_speed = clampf(float(cfg.get_value("gameplay", "combat_speed", DEFAULTS["gameplay/combat_speed"])), 0.5, 2.0)
	auto_battle = bool(cfg.get_value("gameplay", "auto_battle", DEFAULTS["gameplay/auto_battle"]))
	screen_shake = bool(cfg.get_value("gameplay", "screen_shake", DEFAULTS["gameplay/screen_shake"]))
	show_damage_numbers = bool(cfg.get_value("graphics", "show_damage_numbers", DEFAULTS["graphics/show_damage_numbers"]))
	menu_fx = bool(cfg.get_value("graphics", "menu_fx", DEFAULTS["graphics/menu_fx"]))
	fullscreen = bool(cfg.get_value("display", "fullscreen", DEFAULTS["display/fullscreen"]))
	vsync = bool(cfg.get_value("display", "vsync", DEFAULTS["display/vsync"]))

func save_settings() -> void:
	var cfg := ConfigFile.new()
	# Load first so AudioManager's [audio] section is preserved.
	cfg.load(SETTINGS_CFG_PATH)
	cfg.set_value("gameplay", "combat_speed", combat_speed)
	cfg.set_value("gameplay", "auto_battle", auto_battle)
	cfg.set_value("gameplay", "screen_shake", screen_shake)
	cfg.set_value("graphics", "show_damage_numbers", show_damage_numbers)
	cfg.set_value("graphics", "menu_fx", menu_fx)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "vsync", vsync)
	cfg.save(SETTINGS_CFG_PATH)

func reset_to_defaults() -> void:
	combat_speed = DEFAULTS["gameplay/combat_speed"]
	auto_battle = DEFAULTS["gameplay/auto_battle"]
	screen_shake = DEFAULTS["gameplay/screen_shake"]
	show_damage_numbers = DEFAULTS["graphics/show_damage_numbers"]
	menu_fx = DEFAULTS["graphics/menu_fx"]
	fullscreen = DEFAULTS["display/fullscreen"]
	vsync = DEFAULTS["display/vsync"]
	save_settings()
	apply_display_settings()
	changed.emit()

func set_combat_speed(value: float, persist: bool = true) -> void:
	combat_speed = clampf(value, 0.5, 2.0)
	if persist:
		save_settings()
	changed.emit()

func set_auto_battle(enabled: bool, persist: bool = true) -> void:
	auto_battle = enabled
	if persist:
		save_settings()
	changed.emit()

func set_screen_shake(enabled: bool, persist: bool = true) -> void:
	screen_shake = enabled
	if persist:
		save_settings()
	changed.emit()

func set_show_damage_numbers(enabled: bool, persist: bool = true) -> void:
	show_damage_numbers = enabled
	if persist:
		save_settings()
	changed.emit()

func set_menu_fx(enabled: bool, persist: bool = true) -> void:
	menu_fx = enabled
	if persist:
		save_settings()
	changed.emit()

func set_fullscreen(enabled: bool, persist: bool = true) -> void:
	fullscreen = enabled
	apply_display_settings()
	if persist:
		save_settings()
	changed.emit()

func set_vsync(enabled: bool, persist: bool = true) -> void:
	vsync = enabled
	apply_display_settings()
	if persist:
		save_settings()
	changed.emit()

## Pushes window mode / vsync to the OS. Android ignores windowed mode, so the
## calls are guarded rather than assumed to work everywhere.
func apply_display_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	)
