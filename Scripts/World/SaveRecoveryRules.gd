extends RefCounted
## Select the newest parseable save. Legacy saves have revision zero. Revision
## is monotonic per successful save, independent of system clock adjustments.
const MAX_REVISION := 9007199254740000

static func revision(data: Dictionary) -> int:
	if data.is_empty():
		return -1
	if not data.has("save_revision"):
		return 0 # Existing unnumbered saves retain the prior permissive loading behavior.
	# Every numbered save is produced by our current serializer. Reject a
	# parseable but incomplete copy instead of preferring it over a sound backup.
	if not data.get("inventory") is Dictionary or not data.get("owned_mutants") is Array or not data.get("buildings_placed") is Array:
		return -1
	var value: Variant = data["save_revision"]
	if not value is int and not value is float:
		return -1
	var n: float = float(value)
	if not is_finite(n) or n < 0 or n > MAX_REVISION or n != floor(n):
		return -1
	return int(n)

static func choose(primary: Dictionary, backup: Dictionary) -> String:
	var a: int = revision(primary)
	var b: int = revision(backup)
	if a < 0 and b < 0:
		return ""
	# A numbered revision identifies one payload. Equal revisions with
	# different data are ambiguous; fail closed instead of guessing. Legacy
	# unnumbered copies can legitimately differ, so retain old precedence.
	if a > 0 and a == b and primary != backup:
		return ""
	return "backup" if b > a else "primary"
