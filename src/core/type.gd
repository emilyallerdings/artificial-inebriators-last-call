class_name Type
extends RefCounted
## The game's fonts, loaded once on first use (not preloaded: this code also runs before the first import).

static var _kept := {}


static func bold() -> Font: return _font("BarlowCondensed-Bold")
static func semi() -> Font: return _font("BarlowCondensed-SemiBold")
static func sign() -> Font: return _font("Bangers-Regular")
static func streak() -> Font: return _font("Orbitron-Medium") ## Names of killstreaks.


static func _font(n: String) -> Font:
	if not _kept.has(n):
		_kept[n] = load("res://assets/fonts/%s.ttf" % n)
	return _kept[n]
