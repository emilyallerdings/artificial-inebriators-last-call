class_name FilmClip
extends Clip
## A move of somebody who was filmed (FilmBody): which action of the film plays when.
##   FilmClip.of("jab", 0.36, 0.1)                        the whole action in 0.36 s, its blow landing at 0.1 s
##   FilmClip.cut(1.2, [["open", 0.0, 0.5], ["get", 0.5, 1.2, 0.6]])    several, each [action, from, to, blow]
##   A fifth number in a part makes it go round and round: pictures a second.

var parts: Array = []


static func of(act: String, secs: float, blow := -1.0) -> FilmClip:
	return cut(secs, [[act, 0.0, secs, blow]])


static func cut(secs: float, parts_: Array, round_ := false) -> FilmClip:
	var c := FilmClip.new()
	c.length = secs
	c.parts = parts_
	c.legs = true
	c.aims = false
	c.loop = round_
	return c


## [action, picture] at this moment. acts: from film.json.
func at(t: float, acts: Dictionary) -> Array:
	if loop:
		t = fmod(t, length)
	var p: Array = parts[0]
	for q: Array in parts:
		if t >= q[1]:
			p = q
	var a: Dictionary = acts[p[0]]
	var n := int(a.n)
	var gone := maxf(t - p[1], 0.0)
	if p.size() > 4:
		var k := int(gone * p[4])
		if not a.swing:
			return [p[0], k % n]
		k %= 2 * n - 2
		return [p[0], k if k < n else 2 * n - 2 - k]
	var whole: float = maxf(p[2] - p[1], 0.01)
	var u := gone / whole
	var blow: float = p[3] - p[1] if p.size() > 3 and p[3] >= 0.0 else -1.0
	if blow > 0.0 and a.hit > 0.0:
		u = gone / blow * a.hit if gone < blow else a.hit + (gone - blow) / maxf(whole - blow, 0.01) * (1.0 - a.hit)
		return [p[0], clampi(ceili(u * (n - 1) - 0.35), 0, n - 1)]
	return [p[0], clampi(int(u * n), 0, n - 1)]
