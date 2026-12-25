class_name UpdateConfig
extends RefCounted
## Where updates come from. The repository's name is written down here and nowhere else: the build scripts read it from
## this line (tools/release/common.ps1).

const REPO := "emilyallerdings/artificial-inebriators-last-call"
const API := "https://api.github.com"
## The build script writes these into the exported project; a copy run from the project folder has none.
const BUILD_SETTING := "last_call/build_number"

var repo := REPO
## Base name of the exe and the .pck in a release. A friend may have renamed theirs.
var game_file := "LastCall"
## What a release must contain, or it is refused: without the Steam libraries friends couldn't play together.
var required: PackedStringArray = ["LastCall.exe", "LastCall.pck", "steam_api64.dll", "libgodotsteam.windows.template_release.x86_64.dll"]


static func build_number() -> int:
	return int(ProjectSettings.get_setting(BUILD_SETTING, 0))


## "build-14" -> 14; anything else -> 0.
static func number_from_tag(tag: String) -> int:
	if not tag.begins_with("build-"):
		return 0
	var digits := tag.trim_prefix("build-")
	return int(digits) if digits.is_valid_int() and digits.length() < 10 and int(digits) > 0 else 0


## Builds only go up: an older or equal one is never installed, and a development copy (0) never updates itself.
static func is_newer(candidate: int, current: int) -> bool:
	return current > 0 and candidate > current
