extends RefCounted
## Font helpers. Fontsource ships Latin and Latin-Extended (ğ ş ı İ ...) as
## separate files, so we chain the extended file as a fallback.

static var _cache := {}


static func _make(base: String, ext: String) -> Font:
	if _cache.has(base):
		return _cache[base]
	var f: FontFile = load(base)
	f.fallbacks = [load(ext)]
	_cache[base] = f
	return f


static func title() -> Font:
	return _make("res://fonts/cinzel-latin-900-normal.woff2", "res://fonts/cinzel-latin-ext-900-normal.woff2")


static func body(bold := false) -> Font:
	if bold:
		return _make("res://fonts/nunito-latin-800-normal.woff2", "res://fonts/nunito-latin-ext-800-normal.woff2")
	return _make("res://fonts/nunito-latin-600-normal.woff2", "res://fonts/nunito-latin-ext-600-normal.woff2")
