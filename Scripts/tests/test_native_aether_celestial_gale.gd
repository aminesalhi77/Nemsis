extends SceneTree
## Manual Godot smoke test for Aether Celestial Gale (PL7). Not run in the build
## sandbox. Run on PC after rebuilding the native library. No rewards, saves or damage.
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	check(ClassDB.class_exists("NemsisAetherCelestialGale"), "Rebuild the native library: NemsisAetherCelestialGale is missing")
	if not ClassDB.class_exists("NemsisAetherCelestialGale"):
		quit(1)
		return
	var sampler := ClassDB.instantiate("NemsisAetherCelestialGale") as RefCounted
	# Timing for attack_aether: 56 frames at 24 fps, release 17, impact 28, end 56.
	var ribbons := sampler.call("sample_ribbons", 22.0, 24.0, 17.0, 28.0, 56.0, 300.0) as PackedFloat32Array
	check(ribbons.size() == 3 * 25 * 4, "sample_ribbons returns the full packet for a valid frame")
	check(sampler.call("sample_ribbons", 22.0, 0.0, 17.0, 28.0, 56.0, 300.0).is_empty(), "Invalid fps must be rejected")
	check(sampler.call("sample_ribbons", 22.0, 24.0, 28.0, 17.0, 56.0, 300.0).is_empty(), "Out-of-order timing must be rejected")
	check(sampler.call("sample_ribbons", 22.0, 24.0, 17.0, 28.0, 56.0, 0.0).is_empty(), "Zero distance must be rejected")
	var sizes := {
		"sample_charge": 3 * 24 * 4, "sample_motes": 12 * 5, "sample_ribbons": 3 * 25 * 4,
		"sample_stars": 14 * 5, "sample_flares": 18 * 5, "sample_launch": 12 * 5,
		"sample_floor": 3 * 33 * 4, "sample_arcs": 3 * 32 * 4, "sample_burst": 20 * 5,
		"sample_lights": 3 * 5,
	}
	for method: String in sizes:
		check(ClassDB.class_has_method("NemsisAetherCelestialGale", method), "Missing %s" % method)
		var values := sampler.call(method, 22.0, 24.0, 17.0, 28.0, 56.0, 300.0) as PackedFloat32Array
		check(values.size() == sizes[method], "%s returns the full packet for a valid frame" % method)
	var first := sampler.call("sample_ribbons", 21.5, 24.0, 17.0, 28.0, 56.0, 300.0) as PackedFloat32Array
	var second := sampler.call("sample_ribbons", 21.5, 24.0, 17.0, 28.0, 56.0, 300.0) as PackedFloat32Array
	check(first == second, "Samplers must be deterministic for the same frame")
	if failures == 0:
		print("aether celestial gale smoke test: all checks passed")
	quit(failures)
