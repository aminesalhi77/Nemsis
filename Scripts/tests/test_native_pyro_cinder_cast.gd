extends SceneTree
## Manual Godot smoke test for Pyro Cinder Cast (PL6). Not run in the build
## sandbox. Run on PC after rebuilding the native library. No rewards, saves or damage.
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	check(ClassDB.class_exists("NemsisPyroCinderCast"), "Rebuild the native library: NemsisPyroCinderCast is missing")
	if not ClassDB.class_exists("NemsisPyroCinderCast"):
		quit(1)
		return
	var sampler := ClassDB.instantiate("NemsisPyroCinderCast") as RefCounted
	# Timing for attack_pyro: 52 frames at 24 fps, release 17, impact 28, end 52.
	var bolt := sampler.call("sample_bolt", 22.0, 24.0, 17.0, 28.0, 52.0, 300.0) as PackedFloat32Array
	check(bolt.size() == 2 * 25 * 4, "sample_bolt returns the core and halo for a valid frame")
	check(sampler.call("sample_bolt", 22.0, 0.0, 17.0, 28.0, 52.0, 300.0).is_empty(), "Invalid fps must be rejected")
	check(sampler.call("sample_bolt", 22.0, 24.0, 28.0, 17.0, 52.0, 300.0).is_empty(), "Out-of-order timing must be rejected")
	check(sampler.call("sample_bolt", 22.0, 24.0, 17.0, 28.0, 52.0, 0.0).is_empty(), "Zero distance must be rejected")
	var sizes := {
		"sample_charge": 3 * 20 * 4, "sample_motes": 10 * 5, "sample_bolt": 2 * 25 * 4,
		"sample_wisps": 12 * 5, "sample_embers": 20 * 5, "sample_smoke": 12 * 5,
		"sample_launch": 14 * 5, "sample_floor": 3 * 33 * 4, "sample_rings": 2 * 32 * 4,
		"sample_scorch": 28 * 4, "sample_sparks": 18 * 5, "sample_lights": 3 * 5,
	}
	for method: String in sizes:
		check(ClassDB.class_has_method("NemsisPyroCinderCast", method), "Missing %s" % method)
		var values := sampler.call(method, 22.0, 24.0, 17.0, 28.0, 52.0, 300.0) as PackedFloat32Array
		check(values.size() == sizes[method], "%s returns the full packet for a valid frame" % method)
	var first := sampler.call("sample_bolt", 21.5, 24.0, 17.0, 28.0, 52.0, 300.0) as PackedFloat32Array
	var second := sampler.call("sample_bolt", 21.5, 24.0, 17.0, 28.0, 52.0, 300.0) as PackedFloat32Array
	check(first == second, "Samplers must be deterministic for the same frame")
	if failures == 0:
		print("pyro cinder cast smoke test: all checks passed")
	quit(failures)
