extends RefCounted
## Local player preferences, independent of a saved voyage.
const PATH := "user://preferences.cfg"
const SECTION := "comfort"

static func defaults() -> Dictionary:
	return {"volume": 0.86, "sensitivity": 1.0, "invert_y": false, "fixed_fov": false}

static func read(path: String = PATH) -> Dictionary:
	var local := ConfigFile.new()
	if local.load(path) != OK:
		return defaults()
	var values := defaults()
	for k: String in values:
		values[k] = local.get_value(SECTION, k, values[k])
	return normalize(values)

static func write(values: Dictionary, path: String = PATH) -> int:
	var local := ConfigFile.new()
	var clean := normalize(values)
	for k: String in clean:
		local.set_value(SECTION, k, clean[k])
	return local.save(path)

static func normalize(values: Dictionary) -> Dictionary:
	var clean := defaults()
	for k: String in ["volume", "sensitivity"]:
		var v = values.get(k, clean[k])
		if (v is float or v is int) and is_finite(float(v)):
			clean[k] = clampf(float(v), 0.0, 1.0) if k == "volume" else clampf(float(v), 0.45, 1.75)
	for k: String in ["invert_y", "fixed_fov"]:
		if values.get(k) is bool:
			clean[k] = values[k]
	return clean
