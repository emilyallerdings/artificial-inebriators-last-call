extends RefCounted
## Base of a test file: every function named test_* is run by run.gd, with before_each and after_each around it.

var failures: PackedStringArray = []


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func assert_true(v: bool, what := "should be true") -> void:
	check(v, what)


func assert_false(v: bool, what := "should be false") -> void:
	check(not v, what)


func assert_eq(got: Variant, want: Variant, what := "") -> void:
	check(got == want, "%s: got %s, wanted %s" % [what, str(got).left(200), str(want).left(200)])


func assert_ne(got: Variant, not_this: Variant, what := "") -> void:
	check(got != not_this, "%s: is %s" % [what, str(got).left(200)])


func assert_lt(a: float, b: float, what := "") -> void:
	check(a < b, "%s: %s isn't below %s" % [what, a, b])


func assert_has(list: Variant, v: Variant, what := "") -> void:
	check(v in list, "%s: no %s in it" % [what, v])
