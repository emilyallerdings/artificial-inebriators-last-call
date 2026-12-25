extends SceneTree
## Tests of the updater's parts, against a pretend GitHub on this computer. About ten seconds.
##   godot --headless --path . -s res://tests/update/run.gd [-- part_of_a_name]
## The whole thing with real builds: tools/release/test_update.ps1.


func _init() -> void:
	var only := "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
	var ran := 0
	var failed := 0
	for file: String in ["test_parts", "test_job"]:
		var script: GDScript = load("res://tests/update/%s.gd" % file)
		for m in script.get_script_method_list():
			var n: String = m.name
			if not n.begins_with("test_") or (only != "" and not n.contains(only)):
				continue
			var t: RefCounted = script.new()
			t.before_each()
			t.call(n)
			t.after_each()
			ran += 1
			if not t.failures.is_empty():
				failed += 1
				print("FAIL %s.%s" % [file, n])
				for f: String in t.failures:
					print("     ", f)
	print("%s: %d tests, %d failed" % ["PASS" if failed == 0 and ran > 0 else "FAIL", ran, failed])
	quit(0 if failed == 0 and ran > 0 else 1)
