extends RefCounted
## Compare records as represented by the existing JSON save format. No I/O.
## The caller must separately guard against live state changing during migration.
static func matches_serialized_records(saved_records: Variant, current_records: Array) -> bool:
	if not saved_records is Array:
		return false
	var parser := JSON.new()
	if parser.parse(JSON.stringify(current_records)) != OK or not parser.data is Array:
		return false
	return saved_records == parser.data
