extends SceneTree
## Manual Godot smoke test for Aqua Tidal Surge (PL5). Not run in the build
## sandbox. Run on PC after rebuilding the native library. No rewards, saves or damage.
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	check(ClassDB.class_exists("NemsisAquaTidalSurge"), "Rebuild the native library: NemsisAquaTidalSurge is missing")
	if not ClassDB.class_exists("NemsisAquaTidalSurge"):
		quit(1)
		return
	var sampler := ClassDB.instantiate("NemsisAquaTidalSurge") as RefCounted
	# Timing for attack_aqua: 48 frames at 24 fps, release 16, impact 25, end 48.
	var body := sampler.call("sample_body", 21.0, 24.0, 16.0, 25.0, 48.0, 300.0) as PackedFloat32Array
	check(body.size() == 2 * 25 * 4, "sample_body returns both edges of the torrent")
	check(sampler.call("sample_body", 21.0, 0.0, 16.0, 25.0, 48.0, 300.0).is_empty(), "Invalid fps must be rejected")
	check(sampler.call("sample_body", 21.0, 24.0, 25.0, 16.0, 48.0, 300.0).is_empty(), "Out-of-order timing must be rejected")
	check(sampler.call("sample_body", 21.0, 24.0, 16.0, 25.0, 48.0, 0.0).is_empty(), "Zero distance must be rejected")
	var sizes := {
		"sample_charge": 3 * 24 * 4, "sample_orbit": 8 * 5, "sample_body": 2 * 25 * 4,
		"sample_crests": 3 * 13 * 4, "sample_foam": 24 * 5, "sample_droplets": 16 * 5,
		"sample_bubbles": 14 * 5, "sample_ripples": 3 * 33 * 4, "sample_splash": 22 * 5,
		"sample_rings": 2 * 32 * 4, "sample_lights": 3 * 5,
	}
	for method: String in sizes:
		check(ClassDB.class_has_method("NemsisAquaTidalSurge", method), "Missing %s" % method)
		var values := sampler.call(method, 21.0, 24.0, 16.0, 25.0, 48.0, 300.0) as PackedFloat32Array
		check(values.size() == sizes[method], "%s returns the full packet for a valid frame" % method)
	var first := sampler.call("sample_body", 21.5, 24.0, 16.0, 25.0, 48.0, 300.0) as PackedFloat32Array
	var second := sampler.call("sample_body", 21.5, 24.0, 16.0, 25.0, 48.0, 300.0) as PackedFloat32Array
	check(first == second, "Samplers must be deterministic for the same frame")
	if failures == 0:
		print("aqua tidal surge smoke test: all checks passed")
	quit(failures)
