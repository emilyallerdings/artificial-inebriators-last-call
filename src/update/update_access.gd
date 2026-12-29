class_name UpdateAccess
extends RefCounted
## Finds a GitHub sign-in, for when the repository can't be read without one. Tried in order: an environment variable, the
## GitHub CLI, Git's saved login (never opens a window), the key the player typed in. Nothing is ever printed,
## and only the last one is stored (user://update/key.txt), because the player asked for that.

const ENV := "LAST_CALL_TOKEN"
const KEY_PATH := "user://update/key.txt"
const TIMEOUT_MSEC := 6000

## Set from the main thread to stop at once.
var cancelled: bool = false


## Where to look, in order.
func sources() -> Array[Callable]:
	return [from_env, from_gh, from_git, from_file]


func from_env() -> String:
	return clean(OS.get_environment(ENV))


func from_gh() -> String:
	return clean(_run("gh", ["auth", "token", "--hostname", "github.com"], ""))


## Git Credential Manager (or whatever helper git uses), told not to ask anybody anything.
func from_git() -> String:
	OS.set_environment("GIT_TERMINAL_PROMPT", "0")
	OS.set_environment("GCM_INTERACTIVE", "never")
	var out := _run("git", ["-c", "credential.interactive=false", "-c", "core.askPass=", "credential", "fill"], "protocol=https\nhost=github.com\n\n")
	for line: String in out.split("\n"):
		if line.begins_with("password="):
			return clean(line.trim_prefix("password="))
	return ""


func from_file() -> String:
	return clean(FileAccess.get_file_as_string(KEY_PATH)) if FileAccess.file_exists(KEY_PATH) else ""


static func save_key(key: String) -> bool:
	var k := clean(key)
	if k == "":
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(KEY_PATH).get_base_dir())
	var f := FileAccess.open(KEY_PATH, FileAccess.WRITE)
	return f != null and f.store_string(k)


## A key is one word of letters, digits, _ . and -. Anything else could smuggle extra text into a request.
static func clean(raw: String) -> String:
	var k := raw.strip_edges()
	if k.length() < 20 or k.length() > 1000:
		return ""
	for i in k.length():
		var c := k[i]
		if not (c >= "a" and c <= "z" or c >= "A" and c <= "Z" or c >= "0" and c <= "9" or c == "_" or c == "." or c == "-"):
			return ""
	return k


## Runs a program without a window and returns what it printed, or "" if it isn't installed, failed or took too long.
func _run(program: String, args: PackedStringArray, input: String) -> String:
	if cancelled:
		return ""
	var p := OS.execute_with_pipe(program, args, false)
	if p.is_empty():
		return ""
	var io := p["stdio"] as FileAccess
	var pid := int(p["pid"])
	if input != "":
		io.store_string(input)
		io.flush()
	var got := PackedByteArray()
	var t := Time.get_ticks_msec()
	while true:
		var running := OS.is_process_running(pid)
		var b := io.get_buffer(4096)
		got.append_array(b)
		if not running and b.is_empty():
			break
		if cancelled or Time.get_ticks_msec() - t > TIMEOUT_MSEC:
			OS.kill(pid)
			got.clear()
			break
		if b.is_empty():
			OS.delay_msec(10)
	io.close()
	return got.get_string_from_utf8() if not got.is_empty() and OS.get_process_exit_code(pid) == 0 else ""
